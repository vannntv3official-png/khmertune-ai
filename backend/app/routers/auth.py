from fastapi import APIRouter, Depends

from app.models.schemas import TopupIntentRequest, TopupIntentResponse, UserProfile
from app.services.auth_credits import (
    CREDIT_PACKAGES,
    AuthAndCreditService,
    get_auth_service,
    get_current_user,
)

router = APIRouter(prefix="/api", tags=["auth_credits"])


@router.get("/me", response_model=UserProfile)
def get_me(user: UserProfile = Depends(get_current_user)) -> UserProfile:
    return user


@router.get("/credits/packages")
def list_credit_packages() -> dict:
    return {
        "packages": [
            {
                "id": pkg_id,
                "credits": data["credits"],
                "price_usd": data["price_usd"],
            }
            for pkg_id, data in CREDIT_PACKAGES.items()
        ],
        "payment_methods": ["aba_khqr", "google_play", "demo_bonus"],
    }


@router.post("/credits/topup-intent", response_model=TopupIntentResponse)
def create_topup_intent(
    req: TopupIntentRequest,
    user: UserProfile = Depends(get_current_user),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
) -> TopupIntentResponse:
    return auth_service.create_topup_intent(user, req)
