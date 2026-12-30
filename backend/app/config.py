from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "KhmerTune AI API"
    app_version: str = "0.1.0"
    app_mode: Literal["demo", "live"] = "demo"

    host: str = "0.0.0.0"
    port: int = 8000
    public_base_url: str = "http://localhost:8000"

    storage_dir: Path = Path("./storage")

    # Gemini API (supports a single key or comma-separated keys for rotation;
    # automatically detects Google AI Studio AIza* vs Vertex AI Express AQ.* keys)
    gemini_api_key: str = ""
    gemini_model: str = "gemini-2.5-flash"

    # Replicate API
    replicate_api_token: str = ""
    replicate_demucs_version: str = (
        "cjwbw/demucs:25a173108cff36ef9f80f854c162d01df9e6528be175794b81158fa03836d953"
    )
    replicate_voice_clone_model: str = ""

    # Vocal synthesizer: auto | edge_tts | replicate | demo
    vocal_provider: Literal["auto", "edge_tts", "replicate", "demo"] = "auto"

    # Firebase
    firebase_enabled: bool = False
    firebase_credentials_path: str = ""
    firebase_storage_bucket: str = ""

    # Credits & limits
    initial_free_credits: int = 50
    cost_translate_song: int = 5
    cost_generate_cover: int = 15
    cost_export_video: int = 5
    max_song_duration_seconds: int = 360

    @property
    def gemini_api_keys(self) -> list[str]:
        raw = self.gemini_api_key.replace("\n", ",")
        return list(dict.fromkeys(k.strip() for k in raw.split(",") if k.strip()))

    @property
    def effective_gemini_live(self) -> bool:
        return self.app_mode == "live" and bool(self.gemini_api_keys)

    @property
    def effective_replicate_live(self) -> bool:
        return self.app_mode == "live" and bool(self.replicate_api_token.strip())


@lru_cache
def get_settings() -> Settings:
    settings = Settings()
    settings.storage_dir.mkdir(parents=True, exist_ok=True)
    return settings
