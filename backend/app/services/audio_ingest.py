import asyncio
import json
import subprocess
from pathlib import Path
from typing import Tuple

from app.config import Settings

SUPPORTED_AUDIO_EXTS = {".mp3", ".wav", ".m4a", ".aac", ".ogg", ".flac", ".webm", ".mp4"}


def _run_subprocess(cmd: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        check=False,
    )


async def probe_audio_duration(audio_path: Path) -> float:
    """Returns audio duration in seconds using ffprobe."""
    cmd = [
        "ffprobe",
        "-v",
        "quiet",
        "-print_format",
        "json",
        "-show_format",
        str(audio_path),
    ]
    res = await asyncio.to_thread(_run_subprocess, cmd)
    if res.returncode != 0:
        return 0.0
    try:
        info = json.loads(res.stdout)
        return float(info.get("format", {}).get("duration", 0.0))
    except Exception:
        return 0.0


async def normalize_to_wav(input_path: Path, output_wav: Path, max_seconds: int) -> float:
    """Converts any audio format to stereo 44.1kHz WAV and enforces max duration."""
    cmd = [
        "ffmpeg",
        "-y",
        "-i",
        str(input_path),
        "-t",
        str(max_seconds),
        "-ac",
        "2",
        "-ar",
        "44100",
        str(output_wav),
    ]
    res = await asyncio.to_thread(_run_subprocess, cmd)
    if res.returncode != 0 or not output_wav.exists():
        raise RuntimeError(f"FFmpeg audio normalization failed: {res.stderr[-400:]}")
    return await probe_audio_duration(output_wav)


async def generate_demo_song_wav(output_wav: Path, duration_sec: float = 24.0) -> float:
    """Generates a pleasant warm chord progression WAV when a link cannot be fetched in Demo Mode."""
    # Warm gentle chord progression (C major / A minor feel) via FFmpeg sine mix
    expr = (
        "0.22*sin(2*PI*261.63*t)+0.16*sin(2*PI*329.63*t)+"
        "0.14*sin(2*PI*392.00*t)+0.08*sin(2*PI*523.25*t)*"
        "(0.5+0.5*sin(2*PI*0.5*t))"
    )
    cmd = [
        "ffmpeg",
        "-y",
        "-f",
        "lavfi",
        "-i",
        f"aevalsrc={expr}:s=44100:d={duration_sec}",
        "-ac",
        "2",
        str(output_wav),
    ]
    res = await asyncio.to_thread(_run_subprocess, cmd)
    if res.returncode != 0 or not output_wav.exists():
        raise RuntimeError(f"FFmpeg demo audio generation failed: {res.stderr[-300:]}")
    return duration_sec


async def ingest_from_url(
    url: str,
    target_dir: Path,
    settings: Settings,
) -> Tuple[Path, str, str, float]:
    """Downloads audio from YouTube/TikTok using yt-dlp and normalizes to WAV.

    In demo mode, if yt-dlp fails (e.g. offline/restricted link), falls back cleanly
    to a synthesized demo audio track so users can test the full pipeline smoothly.
    """
    raw_template = str(target_dir / "downloaded.%(ext)s")
    normalized_wav = target_dir / "original.wav"

    def _download() -> Tuple[Path, str, str]:
        import yt_dlp

        ydl_opts = {
            "format": "bestaudio/best",
            "outtmpl": raw_template,
            "noplaylist": True,
            "quiet": True,
            "no_warnings": True,
            "socket_timeout": 20,
        }
        with yt_dlp.YoutubeDL(ydl_opts) as ydl:
            info = ydl.extract_info(url, download=True)
            title = info.get("title") or "Untitled Song"
            artist = info.get("uploader") or info.get("artist") or "Unknown Artist"
            downloaded_path = Path(ydl.prepare_filename(info))
            return downloaded_path, title, artist

    try:
        raw_path, title, artist = await asyncio.to_thread(_download)
        duration = await normalize_to_wav(
            raw_path, normalized_wav, settings.max_song_duration_seconds
        )
        return normalized_wav, title, artist, duration
    except Exception as exc:
        if settings.app_mode == "demo":
            duration = await generate_demo_song_wav(normalized_wav, duration_sec=24.0)
            return normalized_wav, "Demo Song from Link", "KhmerTune Demo", duration
        raise RuntimeError(f"Failed to download audio from link: {exc}") from exc
