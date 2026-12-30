import shutil
from typing import Optional

from fastapi import APIRouter, Depends, Header

from app.config import Settings, get_settings
from app.services.lyrics_translator import parse_api_keys, test_gemini_api_key

router = APIRouter(prefix="/api", tags=["health"])


@router.get("/health")
def health_check(
    x_gemini_api_key: Optional[str] = Header(default=None),
    settings: Settings = Depends(get_settings),
) -> dict:
    has_client_key = bool(parse_api_keys(x_gemini_api_key))
    return {
        "status": "ok",
        "app": settings.app_name,
        "version": settings.app_version,
        "mode": "live" if (settings.effective_gemini_live or has_client_key) else settings.app_mode,
        "ffmpeg_available": shutil.which("ffmpeg") is not None,
        "providers": {
            "gemini_live": settings.effective_gemini_live or has_client_key,
            "gemini_source": "app_key"
            if has_client_key
            else ("server_env" if settings.effective_gemini_live else "demo"),
            "replicate_demucs_live": settings.effective_replicate_live,
            "vocal_provider": settings.vocal_provider,
            "firebase_enabled": settings.firebase_enabled,
        },
        "costs": {
            "translate_song": settings.cost_translate_song,
            "generate_cover": settings.cost_generate_cover,
            "export_video": settings.cost_export_video,
        },
    }


@router.post("/ai/test-key")
async def test_ai_key(
    x_gemini_api_key: Optional[str] = Header(default=None),
    settings: Settings = Depends(get_settings),
) -> dict:
    raw = x_gemini_api_key or settings.gemini_api_key
    return await test_gemini_api_key(raw, model=settings.gemini_model)
