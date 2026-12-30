import uuid
from dataclasses import dataclass
from typing import Optional

from fastapi import Depends, Header, HTTPException, status

from app.config import Settings, get_settings
from app.models.schemas import CreditTransaction, TopupIntentRequest, TopupIntentResponse, UserProfile
from app.services.storage import ProjectStorage

CREDIT_PACKAGES = {
    "starter_50": {"credits": 50, "price_usd": 1.99},
    "creator_200": {"credits": 200, "price_usd": 5.99},
    "studio_600": {"credits": 600, "price_usd": 14.99},
}


@dataclass
class AuthContext:
    user_id: str
    email: Optional[str] = None
    display_name: Optional[str] = None
    is_demo_user: bool = True


class AuthAndCreditService:
    def __init__(self, settings: Settings, storage: ProjectStorage) -> None:
        self.settings = settings
        self.storage = storage

    def resolve_user(
        self,
        authorization: Optional[str],
        x_demo_user: Optional[str],
    ) -> UserProfile:
        ctx = self._verify_token(authorization, x_demo_user)
        return self.storage.get_or_create_user(
            user_id=ctx.user_id,
            email=ctx.email,
            display_name=ctx.display_name,
            is_demo_user=ctx.is_demo_user,
        )

    def _verify_token(
        self,
        authorization: Optional[str],
        x_demo_user: Optional[str],
    ) -> AuthContext:
        if (
            self.settings.firebase_enabled
            and authorization
            and authorization.lower().startswith("bearer ")
        ):
            token = authorization.split(" ", 1)[1].strip()
            try:
                from firebase_admin import auth as fb_auth

                decoded = fb_auth.verify_id_token(token)
                return AuthContext(
                    user_id=decoded["uid"],
                    email=decoded.get("email"),
                    display_name=decoded.get("name") or decoded.get("email"),
                    is_demo_user=False,
                )
            except Exception as exc:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail=f"Invalid Firebase auth token: {exc}",
                ) from exc

        # Demo / Local Guest fallback when Firebase Auth is not enforced
        guest_id = (x_demo_user or "demo_user").strip() or "demo_user"
        return AuthContext(
            user_id=guest_id,
            email="demo@khmertune.ai",
            display_name="KhmerTune Demo",
            is_demo_user=True,
        )

    def charge_credits(
        self,
        user: UserProfile,
        amount: int,
        reason: str,
        song_id: Optional[str] = None,
    ) -> UserProfile:
        if amount <= 0:
            return user
        if user.credits < amount:
            raise HTTPException(
                status_code=status.HTTP_402_PAYMENT_REQUIRED,
                detail=(
                    f"Insufficient credits. Required: {amount}, available: {user.credits}. "
                    "សូមបញ្ចូល Credit បន្ថែម ឬប្រើ Demo Bonus។"
                ),
            )
        user.credits -= amount
        user.transactions.insert(
            0,
            CreditTransaction(
                id=uuid.uuid4().hex[:12],
                amount=-amount,
                reason=reason,
                song_id=song_id,
            ),
        )
        user.transactions = user.transactions[:50]
        return self.storage.save_user(user)

    def refund_credits(
        self,
        user_id: str,
        amount: int,
        reason: str,
        song_id: Optional[str] = None,
    ) -> None:
        if amount <= 0:
            return
        user = self.storage.get_or_create_user(user_id=user_id)
        user.credits += amount
        user.transactions.insert(
            0,
            CreditTransaction(
                id=uuid.uuid4().hex[:12],
                amount=amount,
                reason=reason,
                song_id=song_id,
            ),
        )
        user.transactions = user.transactions[:50]
        self.storage.save_user(user)

    def create_topup_intent(
        self,
        user: UserProfile,
        req: TopupIntentRequest,
    ) -> TopupIntentResponse:
        pkg = CREDIT_PACKAGES[req.package_id]
        intent_id = f"topup_{uuid.uuid4().hex[:12]}"

        if req.payment_method == "demo_bonus" or self.settings.app_mode == "demo":
            user.credits += pkg["credits"]
            user.transactions.insert(
                0,
                CreditTransaction(
                    id=intent_id,
                    amount=pkg["credits"],
                    reason=f"Top-up ({req.package_id} via {req.payment_method})",
                ),
            )
            user.transactions = user.transactions[:50]
            self.storage.save_user(user)
            return TopupIntentResponse(
                intent_id=intent_id,
                package_id=req.package_id,
                credits_to_add=pkg["credits"],
                price_usd=pkg["price_usd"],
                payment_method=req.payment_method,
                status="credited_demo",
                message="បានបន្ថែម Credit សាកល្បងដោយជោគជ័យ (Demo Mode)!",
                new_balance=user.credits,
            )

        return TopupIntentResponse(
            intent_id=intent_id,
            package_id=req.package_id,
            credits_to_add=pkg["credits"],
            price_usd=pkg["price_usd"],
            payment_method=req.payment_method,
            status="pending_provider",
            message=(
                "Payment intent created. Connect ABA PayWay KHQR or Google Play "
                "Billing webhook to fulfill live purchases."
            ),
            new_balance=user.credits,
        )


def get_storage(settings: Settings = Depends(get_settings)) -> ProjectStorage:
    return ProjectStorage(settings)


def get_auth_service(
    settings: Settings = Depends(get_settings),
    storage: ProjectStorage = Depends(get_storage),
) -> AuthAndCreditService:
    return AuthAndCreditService(settings, storage)


def get_current_user(
    authorization: Optional[str] = Header(default=None),
    x_demo_user: Optional[str] = Header(default=None),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
) -> UserProfile:
    return auth_service.resolve_user(authorization, x_demo_user)
