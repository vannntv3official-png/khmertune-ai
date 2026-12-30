from datetime import datetime, timezone
from enum import Enum
from typing import Literal, Optional

from pydantic import BaseModel, Field


class SongStatus(str, Enum):
    QUEUED = "queued"
    INGESTING = "ingesting"
    SEPARATING_STEMS = "separating_stems"
    TRANSLATING_LYRICS = "translating_lyrics"
    LYRICS_READY = "lyrics_ready"
    GENERATING_COVER = "generating_cover"
    COMPLETED = "completed"
    FAILED = "failed"


class VoiceStyle(str, Enum):
    FEMALE_KHMER = "female_khmer"
    MALE_KHMER = "male_khmer"
    CLONE_ORIGINAL = "clone_original"


class LyricLine(BaseModel):
    id: str
    start_sec: float = Field(..., ge=0.0)
    end_sec: float = Field(..., ge=0.0)
    original_text: str
    khmer_literal: str
    khmer_singable: str
    syllable_count: int = 0


class SongTracks(BaseModel):
    original_url: Optional[str] = None
    vocals_url: Optional[str] = None
    instrumental_url: Optional[str] = None
    khmer_vocal_url: Optional[str] = None
    khmer_mix_url: Optional[str] = None
    exported_mp3_url: Optional[str] = None
    exported_video_url: Optional[str] = None


class SongProject(BaseModel):
    id: str
    user_id: str
    title: str
    artist: str = "Unknown Artist"
    source_type: Literal["upload", "link"]
    source_url: Optional[str] = None
    source_language: str = "Auto"
    duration_sec: float = 0.0
    status: SongStatus = SongStatus.QUEUED
    progress: int = Field(default=0, ge=0, le=100)
    status_message: str = "កំពុងរៀបចំ..."
    error_message: Optional[str] = None
    voice_style: VoiceStyle = VoiceStyle.FEMALE_KHMER
    lyrics: list[LyricLine] = Field(default_factory=list)
    tracks: SongTracks = Field(default_factory=SongTracks)
    credits_spent: int = 0
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    updated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class CreateSongFromLinkRequest(BaseModel):
    url: str = Field(..., min_length=8)
    title: Optional[str] = None
    artist: Optional[str] = None


class UpdateLyricsRequest(BaseModel):
    lyrics: list[LyricLine]


class GenerateCoverRequest(BaseModel):
    voice_style: VoiceStyle = VoiceStyle.FEMALE_KHMER
    use_singable_lyrics: bool = True
    vocal_gain_db: float = Field(default=0.0, ge=-24.0, le=12.0)
    instrumental_gain_db: float = Field(default=-1.5, ge=-24.0, le=12.0)


class ExportMixRequest(BaseModel):
    original_vocal_volume: float = Field(default=0.0, ge=0.0, le=1.5)
    khmer_vocal_volume: float = Field(default=1.0, ge=0.0, le=1.5)
    instrumental_volume: float = Field(default=0.9, ge=0.0, le=1.5)


class ExportVideoRequest(BaseModel):
    aspect_ratio: Literal["9:16", "1:1"] = "9:16"
    lyric_mode: Literal["singable", "literal"] = "singable"
    show_original_lyrics: bool = True
    original_vocal_volume: float = Field(default=0.0, ge=0.0, le=1.5)
    khmer_vocal_volume: float = Field(default=1.0, ge=0.0, le=1.5)
    instrumental_volume: float = Field(default=0.9, ge=0.0, le=1.5)


class CreditTransaction(BaseModel):
    id: str
    amount: int  # positive = topup/bonus, negative = usage
    reason: str
    song_id: Optional[str] = None
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class UserProfile(BaseModel):
    user_id: str
    email: Optional[str] = None
    display_name: str = "Guest User"
    credits: int
    is_demo_user: bool = True
    transactions: list[CreditTransaction] = Field(default_factory=list)


class TopupIntentRequest(BaseModel):
    package_id: Literal["starter_50", "creator_200", "studio_600"]
    payment_method: Literal["aba_khqr", "google_play", "demo_bonus"] = "aba_khqr"


class TopupIntentResponse(BaseModel):
    intent_id: str
    package_id: str
    credits_to_add: int
    price_usd: float
    payment_method: str
    status: Literal["pending_provider", "credited_demo"]
    message: str
    new_balance: int
