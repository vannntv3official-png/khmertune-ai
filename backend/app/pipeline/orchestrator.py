from pathlib import Path
from typing import Optional

from app.config import Settings
from app.models.schemas import GenerateCoverRequest, SongStatus
from app.services.audio_ingest import ingest_from_url, normalize_to_wav
from app.services.auth_credits import AuthAndCreditService
from app.services.lyrics_translator import get_lyrics_translator
from app.services.media_exporter import mix_tracks_to_mp3
from app.services.stem_separator import get_stem_separator
from app.services.storage import ProjectStorage
from app.services.vocal_synthesizer import get_vocal_synthesizer


class SongPipelineOrchestrator:
    """Runs Stage 1 (Ingest -> Stem Separation -> Gemini Khmer Lyrics)
    and Stage 2 (Khmer AI Vocal Synthesis -> Remix) asynchronously.
    """

    def __init__(
        self,
        settings: Settings,
        storage: ProjectStorage,
        auth_service: AuthAndCreditService,
    ) -> None:
        self.settings = settings
        self.storage = storage
        self.auth_service = auth_service

    async def run_stage_one(
        self,
        song_id: str,
        raw_upload_path: Optional[Path] = None,
        source_url: Optional[str] = None,
        credits_charged: int = 0,
        gemini_api_key_override: Optional[str] = None,
    ) -> None:
        song = self.storage.get_song(song_id)
        if song is None:
            return
        song_dir = self.storage.song_dir(song_id)
        original_wav = song_dir / "original.wav"

        try:
            # 1. Audio Ingest & Normalization
            song.status = SongStatus.INGESTING
            song.progress = 15
            song.status_message = "កំពុងរៀបចំឯកសារសំឡេង..."
            self.storage.save_song(song)

            if raw_upload_path is not None:
                duration = await normalize_to_wav(
                    raw_upload_path,
                    original_wav,
                    self.settings.max_song_duration_seconds,
                )
            elif source_url:
                original_wav, fetched_title, fetched_artist, duration = await ingest_from_url(
                    source_url, song_dir, self.settings
                )
                if song.title == "Song from Link" and fetched_title:
                    song.title = fetched_title
                if song.artist == "Unknown Artist" and fetched_artist:
                    song.artist = fetched_artist
            else:
                raise RuntimeError("No audio file or source URL provided.")

            song.duration_sec = round(duration, 2)
            song.tracks.original_url = self.storage.media_url(song_id, "original.wav")

            # 2. Stem Separation (Vocals + Instrumental)
            song.status = SongStatus.SEPARATING_STEMS
            song.progress = 45
            song.status_message = "កំពុងបំបែកសំឡេងច្រៀង និងភ្លេងដើម (Demucs)..."
            self.storage.save_song(song)

            separator = get_stem_separator(self.settings)
            vocals_wav, inst_wav = await separator.separate(original_wav, song_dir)
            song.tracks.vocals_url = self.storage.media_url(song_id, vocals_wav.name)
            song.tracks.instrumental_url = self.storage.media_url(song_id, inst_wav.name)

            # 3. Transcription & Singable Khmer Translation
            song.status = SongStatus.TRANSLATING_LYRICS
            song.progress = 75
            song.status_message = "កំពុងស្តាប់ និងបកប្រែទំនុកច្រៀងជាភាសាខ្មែរ (Gemini AI)..."
            self.storage.save_song(song)

            translator = get_lyrics_translator(
                self.settings,
                api_key_override=gemini_api_key_override,
            )
            detected_lang, lines = await translator.transcribe_and_translate(
                vocals_wav, song.duration_sec
            )

            song.source_language = detected_lang
            song.lyrics = lines
            song.status = SongStatus.LYRICS_READY
            song.progress = 100
            song.status_message = "ទំនុកច្រៀងខ្មែររួចរាល់! អាចកែសម្រួល រួចចុចបង្កើត AI Cover។"
            self.storage.save_song(song)

        except Exception as exc:
            song.status = SongStatus.FAILED
            song.error_message = str(exc)
            song.status_message = "ដំណើរការបរាជ័យ សូមព្យាយាមម្តងទៀត"
            self.storage.save_song(song)
            if credits_charged > 0:
                self.auth_service.refund_credits(
                    user_id=song.user_id,
                    amount=credits_charged,
                    reason="Refund: Stage 1 processing failed",
                    song_id=song_id,
                )

    async def run_stage_two_cover(
        self,
        song_id: str,
        req: GenerateCoverRequest,
        credits_charged: int = 0,
    ) -> None:
        song = self.storage.get_song(song_id)
        if song is None:
            return
        song_dir = self.storage.song_dir(song_id)
        inst_wav = song_dir / "instrumental.wav"
        orig_vocals = song_dir / "vocals.wav"

        try:
            song.voice_style = req.voice_style
            song.status = SongStatus.GENERATING_COVER
            song.progress = 30
            song.status_message = "កំពុងបង្កើតសំឡេងច្រៀង AI ជាភាសាខ្មែរ..."
            self.storage.save_song(song)

            synthesizer = get_vocal_synthesizer(self.settings)
            khmer_vocals_wav = await synthesizer.synthesize_vocals(
                lyrics=song.lyrics,
                voice_style=req.voice_style,
                duration_sec=song.duration_sec,
                use_singable=req.use_singable_lyrics,
                reference_vocals_wav=orig_vocals if orig_vocals.exists() else None,
                out_dir=song_dir,
            )

            song.progress = 75
            song.status_message = "កំពុងលាយសំឡេងខ្មែរជាមួយភ្លេងដើម..."
            self.storage.save_song(song)

            khmer_mix_mp3 = song_dir / "khmer_cover_mix.mp3"
            # Convert dB gains to linear amplitude ratios
            vocal_vol = 10 ** (req.vocal_gain_db / 20.0)
            inst_vol = 10 ** (req.instrumental_gain_db / 20.0)

            await mix_tracks_to_mp3(
                instrumental_wav=inst_wav,
                original_vocals_wav=None,
                khmer_vocals_wav=khmer_vocals_wav,
                output_mp3=khmer_mix_mp3,
                instrumental_volume=inst_vol,
                original_vocal_volume=0.0,
                khmer_vocal_volume=vocal_vol,
            )

            song.tracks.khmer_vocal_url = self.storage.media_url(
                song_id, khmer_vocals_wav.name
            )
            song.tracks.khmer_mix_url = self.storage.media_url(
                song_id, khmer_mix_mp3.name
            )
            song.status = SongStatus.COMPLETED
            song.progress = 100
            song.status_message = "បង្កើត AI Khmer Cover រួចរាល់!"
            self.storage.save_song(song)

        except Exception as exc:
            song.status = SongStatus.LYRICS_READY
            song.error_message = str(exc)
            song.status_message = f"បង្កើត AI Cover មិនបានសម្រេច៖ {exc}"
            self.storage.save_song(song)
            if credits_charged > 0:
                self.auth_service.refund_credits(
                    user_id=song.user_id,
                    amount=credits_charged,
                    reason="Refund: AI Cover generation failed",
                    song_id=song_id,
                )
