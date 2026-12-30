import shutil

from fastapi import APIRouter, Depends

from app.config import Settings, get_settings

router = APIRouter(prefix="/api", tags=["health"])


@router.get("/health")
def health_check(settings: Settings = Depends(get_settings)) -> dict:
    return {
        "status": "ok",
        "app": settings.app_name,
        "version": settings.app_version,
        "mode": settings.app_mode,
        "ffmpeg_available": shutil.which("ffmpeg") is not None,
        "providers": {
            "gemini_live": settings.effective_gemini_live,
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
