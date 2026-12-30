import uuid
from pathlib import Path
from typing import Optional

from fastapi import (
    APIRouter,
    BackgroundTasks,
    Depends,
    File,
    Form,
    Header,
    HTTPException,
    UploadFile,
    status,
)

from app.config import Settings, get_settings
from app.models.schemas import (
    CreateSongFromLinkRequest,
    ExportMixRequest,
    ExportVideoRequest,
    GenerateCoverRequest,
    SongProject,
    SongStatus,
    UpdateLyricsRequest,
    UserProfile,
)
from app.pipeline.orchestrator import SongPipelineOrchestrator
from app.services.audio_ingest import SUPPORTED_AUDIO_EXTS
from app.services.auth_credits import (
    AuthAndCreditService,
    get_auth_service,
    get_current_user,
    get_storage,
)
from app.services.media_exporter import export_lyric_video_mp4, mix_tracks_to_mp3
from app.services.storage import ProjectStorage

router = APIRouter(prefix="/api/songs", tags=["songs"])


def _get_orchestrator(
    settings: Settings = Depends(get_settings),
    storage: ProjectStorage = Depends(get_storage),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
) -> SongPipelineOrchestrator:
    return SongPipelineOrchestrator(settings, storage, auth_service)


def _require_owned_song(
    song_id: str,
    user: UserProfile,
    storage: ProjectStorage,
) -> SongProject:
    song = storage.get_song(song_id)
    if song is None or song.user_id != user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Song project not found.",
        )
    return song


@router.get("", response_model=list[SongProject])
def list_songs(
    user: UserProfile = Depends(get_current_user),
    storage: ProjectStorage = Depends(get_storage),
) -> list[SongProject]:
    return storage.list_songs(user.user_id)


@router.get("/{song_id}", response_model=SongProject)
def get_song(
    song_id: str,
    user: UserProfile = Depends(get_current_user),
    storage: ProjectStorage = Depends(get_storage),
) -> SongProject:
    return _require_owned_song(song_id, user, storage)


@router.post("/upload", response_model=SongProject, status_code=status.HTTP_201_CREATED)
async def upload_song(
    background_tasks: BackgroundTasks,
    file: UploadFile = File(...),
    title: Optional[str] = Form(default=None),
    artist: Optional[str] = Form(default=None),
    x_gemini_api_key: Optional[str] = Header(default=None),
    user: UserProfile = Depends(get_current_user),
    settings: Settings = Depends(get_settings),
    storage: ProjectStorage = Depends(get_storage),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
    orchestrator: SongPipelineOrchestrator = Depends(_get_orchestrator),
) -> SongProject:
    filename = file.filename or "upload.mp3"
    ext = Path(filename).suffix.lower() or ".mp3"
    if ext not in SUPPORTED_AUDIO_EXTS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported audio format '{ext}'. Supported: {sorted(SUPPORTED_AUDIO_EXTS)}",
        )

    song_id = uuid.uuid4().hex[:12]
    cost = settings.cost_translate_song
    auth_service.charge_credits(
        user,
        cost,
        reason=f"Translate uploaded song: {title or Path(filename).stem}",
        song_id=song_id,
    )

    song_dir = storage.song_dir(song_id)
    raw_path = song_dir / f"raw_upload{ext}"
    content = await file.read()
    if not content:
        auth_service.refund_credits(user.user_id, cost, "Refund: empty upload", song_id)
        raise HTTPException(status_code=400, detail="Uploaded audio file is empty.")
    raw_path.write_bytes(content)

    clean_title = (title or Path(filename).stem).strip() or "Untitled Song"
    clean_artist = (artist or "Unknown Artist").strip() or "Unknown Artist"

    song = SongProject(
        id=song_id,
        user_id=user.user_id,
        title=clean_title,
        artist=clean_artist,
        source_type="upload",
        status=SongStatus.QUEUED,
        progress=5,
        status_message="បានទទួលឯកសារសំឡេង កំពុងចាប់ផ្តើមវិភាគ...",
        credits_spent=cost,
    )
    storage.save_song(song)

    background_tasks.add_task(
        orchestrator.run_stage_one,
        song_id=song_id,
        raw_upload_path=raw_path,
        source_url=None,
        credits_charged=cost,
        gemini_api_key_override=x_gemini_api_key,
    )
    return song


@router.post("/from-link", response_model=SongProject, status_code=status.HTTP_201_CREATED)
async def create_song_from_link(
    req: CreateSongFromLinkRequest,
    background_tasks: BackgroundTasks,
    x_gemini_api_key: Optional[str] = Header(default=None),
    user: UserProfile = Depends(get_current_user),
    settings: Settings = Depends(get_settings),
    storage: ProjectStorage = Depends(get_storage),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
    orchestrator: SongPipelineOrchestrator = Depends(_get_orchestrator),
) -> SongProject:
    song_id = uuid.uuid4().hex[:12]
    cost = settings.cost_translate_song
    auth_service.charge_credits(
        user,
        cost,
        reason=f"Translate song from link: {req.title or req.url[:40]}",
        song_id=song_id,
    )

    song = SongProject(
        id=song_id,
        user_id=user.user_id,
        title=(req.title or "Song from Link").strip(),
        artist=(req.artist or "Unknown Artist").strip(),
        source_type="link",
        source_url=req.url.strip(),
        status=SongStatus.QUEUED,
        progress=5,
        status_message="កំពុងទាញយកសំឡេងពីតំណភ្ជាប់...",
        credits_spent=cost,
    )
    storage.save_song(song)

    background_tasks.add_task(
        orchestrator.run_stage_one,
        song_id=song_id,
        raw_upload_path=None,
        source_url=req.url.strip(),
        credits_charged=cost,
        gemini_api_key_override=x_gemini_api_key,
    )
    return song


@router.put("/{song_id}/lyrics", response_model=SongProject)
def update_lyrics(
    song_id: str,
    req: UpdateLyricsRequest,
    user: UserProfile = Depends(get_current_user),
    storage: ProjectStorage = Depends(get_storage),
) -> SongProject:
    song = _require_owned_song(song_id, user, storage)
    song.lyrics = req.lyrics
    song.status_message = "បានរក្សាទុកទំនុកច្រៀងខ្មែរដែលបានកែសម្រួល!"
    return storage.save_song(song)


@router.post("/{song_id}/generate-cover", response_model=SongProject)
async def generate_cover(
    song_id: str,
    req: GenerateCoverRequest,
    background_tasks: BackgroundTasks,
    user: UserProfile = Depends(get_current_user),
    settings: Settings = Depends(get_settings),
    storage: ProjectStorage = Depends(get_storage),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
    orchestrator: SongPipelineOrchestrator = Depends(_get_orchestrator),
) -> SongProject:
    song = _require_owned_song(song_id, user, storage)
    if song.status not in {SongStatus.LYRICS_READY, SongStatus.COMPLETED}:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Song must finish lyrics translation first (current status: {song.status.value}).",
        )

    cost = settings.cost_generate_cover
    auth_service.charge_credits(
        user,
        cost,
        reason=f"Generate AI Khmer cover ({req.voice_style.value})",
        song_id=song_id,
    )
    song.credits_spent += cost
    song.voice_style = req.voice_style
    song.status = SongStatus.GENERATING_COVER
    song.progress = 15
    song.status_message = "កំពុងចាប់ផ្តើមបង្កើតសំឡេងច្រៀង AI ជាភាសាខ្មែរ..."
    storage.save_song(song)

    background_tasks.add_task(
        orchestrator.run_stage_two_cover,
        song_id=song_id,
        req=req,
        credits_charged=cost,
    )
    return song


@router.post("/{song_id}/export/mp3", response_model=SongProject)
async def export_custom_mp3(
    song_id: str,
    req: ExportMixRequest,
    user: UserProfile = Depends(get_current_user),
    storage: ProjectStorage = Depends(get_storage),
) -> SongProject:
    song = _require_owned_song(song_id, user, storage)
    song_dir = storage.song_dir(song_id)
    inst_wav = song_dir / "instrumental.wav"
    if not inst_wav.exists():
        raise HTTPException(status_code=409, detail="Instrumental stem is not ready yet.")

    orig_vox = song_dir / "vocals.wav"
    khmer_vox = song_dir / "khmer_vocals.wav"
    out_mp3 = song_dir / "exported_mix.mp3"

    await mix_tracks_to_mp3(
        instrumental_wav=inst_wav,
        original_vocals_wav=orig_vox if orig_vox.exists() else None,
        khmer_vocals_wav=khmer_vox if khmer_vox.exists() else None,
        output_mp3=out_mp3,
        instrumental_volume=req.instrumental_volume,
        original_vocal_volume=req.original_vocal_volume,
        khmer_vocal_volume=req.khmer_vocal_volume,
    )
    song.tracks.exported_mp3_url = storage.media_url(song_id, out_mp3.name)
    song.status_message = "បានបង្កើតឯកសារ MP3 រួចរាល់!"
    return storage.save_song(song)


@router.post("/{song_id}/export/video", response_model=SongProject)
async def export_lyric_video(
    song_id: str,
    req: ExportVideoRequest,
    user: UserProfile = Depends(get_current_user),
    settings: Settings = Depends(get_settings),
    storage: ProjectStorage = Depends(get_storage),
    auth_service: AuthAndCreditService = Depends(get_auth_service),
) -> SongProject:
    song = _require_owned_song(song_id, user, storage)
    song_dir = storage.song_dir(song_id)
    inst_wav = song_dir / "instrumental.wav"
    if not inst_wav.exists():
        raise HTTPException(status_code=409, detail="Instrumental stem is not ready yet.")

    cost = settings.cost_export_video
    auth_service.charge_credits(
        user,
        cost,
        reason=f"Export lyric video ({req.aspect_ratio})",
        song_id=song_id,
    )

    try:
        orig_vox = song_dir / "vocals.wav"
        khmer_vox = song_dir / "khmer_vocals.wav"
        video_mix_mp3 = song_dir / "video_audio_mix.mp3"
        await mix_tracks_to_mp3(
            instrumental_wav=inst_wav,
            original_vocals_wav=orig_vox if orig_vox.exists() else None,
            khmer_vocals_wav=khmer_vox if khmer_vox.exists() else None,
            output_mp3=video_mix_mp3,
            instrumental_volume=req.instrumental_volume,
            original_vocal_volume=req.original_vocal_volume,
            khmer_vocal_volume=req.khmer_vocal_volume,
        )

        out_mp4 = song_dir / "khmertune_lyric_video.mp4"
        await export_lyric_video_mp4(
            mixed_audio=video_mix_mp3,
            lyrics=song.lyrics,
            title=song.title,
            output_mp4=out_mp4,
            aspect_ratio=req.aspect_ratio,
            lyric_mode=req.lyric_mode,
            show_original=req.show_original_lyrics,
        )
        song.credits_spent += cost
        song.tracks.exported_video_url = storage.media_url(song_id, out_mp4.name)
        song.status_message = "បានបង្កើតវីដេអូទំនុកច្រៀង (MP4) រួចរាល់!"
        return storage.save_song(song)
    except Exception as exc:
        auth_service.refund_credits(
            user.user_id, cost, "Refund: lyric video export failed", song_id
        )
        raise HTTPException(status_code=500, detail=f"Video export failed: {exc}") from exc


@router.delete("/{song_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_song(
    song_id: str,
    user: UserProfile = Depends(get_current_user),
    storage: ProjectStorage = Depends(get_storage),
) -> None:
    deleted = storage.delete_song(song_id, user.user_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Song project not found.")
