import asyncio
import subprocess
from pathlib import Path
from typing import Optional

from app.models.schemas import LyricLine


def _ass_timestamp(seconds: float) -> str:
    total_cs = max(0, int(round(seconds * 100)))
    cs = total_cs % 100
    total_sec = total_cs // 100
    s = total_sec % 60
    m = (total_sec // 60) % 60
    h = total_sec // 3600
    return f"{h}:{m:02d}:{s:02d}.{cs:02d}"


def _escape_ass_text(text: str) -> str:
    return text.replace("\\", "\\\\").replace("{", "\\{").replace("}", "\\}").replace("\n", "\\N")


def write_khmer_ass_subtitles(
    lyrics: list[LyricLine],
    ass_path: Path,
    title: str,
    lyric_mode: str = "singable",
    show_original: bool = True,
    width: int = 720,
    height: int = 1280,
) -> Path:
    """Creates a styled ASS subtitle file with Khmer Unicode support for TikTok/Reels export."""
    header = f"""[Script Info]
ScriptType: v4.00+
PlayResX: {width}
PlayResY: {height}
WrapStyle: 1
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Title,Noto Sans Khmer,34,&H0064D8FF,&H00FFFFFF,&H00181210,&H80000000,1,0,0,0,100,100,0,0,1,2,1,8,48,48,90,1
Style: KhmerMain,Noto Sans Khmer,44,&H00FFFFFF,&H004FD1FF,&H00101018,&H64000000,1,0,0,0,100,100,0,0,1,3,2,5,48,48,180,1
Style: OriginalSub,Arial,26,&H00C8D0E0,&H00FFFFFF,&H00101018,&H64000000,0,0,0,0,100,100,0,0,1,2,1,2,48,48,260,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
    events: list[str] = []
    max_end = max((line.end_sec for line in lyrics), default=15.0)
    events.append(
        f"Dialogue: 0,0:00:00.00,{_ass_timestamp(max_end)},Title,,0,0,0,,{_escape_ass_text(title)} • KhmerTune AI"
    )
    for line in lyrics:
        khmer_text = line.khmer_singable if lyric_mode == "singable" else line.khmer_literal
        start_ts = _ass_timestamp(line.start_sec)
        end_ts = _ass_timestamp(max(line.end_sec, line.start_sec + 0.5))
        events.append(
            f"Dialogue: 1,{start_ts},{end_ts},KhmerMain,,0,0,0,,{_escape_ass_text(khmer_text)}"
        )
        if show_original and line.original_text.strip():
            events.append(
                f"Dialogue: 1,{start_ts},{end_ts},OriginalSub,,0,0,0,,{_escape_ass_text(line.original_text)}"
            )

    ass_path.write_text(header + "\n".join(events) + "\n", encoding="utf-8-sig")
    return ass_path


async def mix_tracks_to_mp3(
    instrumental_wav: Path,
    original_vocals_wav: Optional[Path],
    khmer_vocals_wav: Optional[Path],
    output_mp3: Path,
    instrumental_volume: float = 0.9,
    original_vocal_volume: float = 0.0,
    khmer_vocal_volume: float = 1.0,
) -> Path:
    """Mixes instrumental + optional original vocals + optional Khmer AI vocals to 192kbps MP3."""
    inputs: list[tuple[Path, float]] = [(instrumental_wav, instrumental_volume)]
    if original_vocals_wav and original_vocals_wav.exists() and original_vocal_volume > 0.001:
        inputs.append((original_vocals_wav, original_vocal_volume))
    if khmer_vocals_wav and khmer_vocals_wav.exists() and khmer_vocal_volume > 0.001:
        inputs.append((khmer_vocals_wav, khmer_vocal_volume))

    cmd = ["ffmpeg", "-y"]
    filter_parts: list[str] = []
    mix_labels: list[str] = []
    for idx, (track_path, vol) in enumerate(inputs):
        cmd.extend(["-i", str(track_path)])
        filter_parts.append(f"[{idx}:a]volume={vol:.3f}[a{idx}]")
        mix_labels.append(f"[a{idx}]")

    if len(inputs) == 1:
        filter_complex = f"{filter_parts[0]};[a0]alimiter=limit=0.95[out]"
    else:
        filter_complex = (
            ";".join(filter_parts)
            + f";{''.join(mix_labels)}amix=inputs={len(inputs)}:duration=first:normalize=0,alimiter=limit=0.95[out]"
        )

    cmd.extend(
        [
            "-filter_complex",
            filter_complex,
            "-map",
            "[out]",
            "-codec:a",
            "libmp3lame",
            "-b:a",
            "192k",
            str(output_mp3),
        ]
    )
    res = await asyncio.to_thread(subprocess.run, cmd, capture_output=True, text=True)
    if res.returncode != 0 or not output_mp3.exists():
        raise RuntimeError(f"FFmpeg audio mix failed: {res.stderr[-400:]}")
    return output_mp3


async def export_lyric_video_mp4(
    mixed_audio: Path,
    lyrics: list[LyricLine],
    title: str,
    output_mp4: Path,
    aspect_ratio: str = "9:16",
    lyric_mode: str = "singable",
    show_original: bool = True,
) -> Path:
    """Renders a TikTok/Reels vertical (9:16) or square (1:1) lyric video with animated waveform."""
    width, height = (720, 1280) if aspect_ratio == "9:16" else (720, 720)
    ass_path = output_mp4.parent / "lyrics.ass"
    write_khmer_ass_subtitles(
        lyrics=lyrics,
        ass_path=ass_path,
        title=title,
        lyric_mode=lyric_mode,
        show_original=show_original,
        width=width,
        height=height,
    )

    # Escape Windows drive colon and backslashes for FFmpeg ass filter
    ass_filter_path = str(ass_path.resolve()).replace("\\", "/").replace(":", "\\:")
    wave_y = height - 220

    filter_complex = (
        f"color=c=0x0E0F1A:s={width}x{height}:r=24[bg];"
        f"[0:a]showwaves=s={width}x150:mode=cline:rate=24:colors=0xFFB84D|0x6C63FF[wave];"
        f"[bg][wave]overlay=0:{wave_y}[v1];"
        f"[v1]ass='{ass_filter_path}'[vout]"
    )

    cmd = [
        "ffmpeg",
        "-y",
        "-i",
        str(mixed_audio),
        "-filter_complex",
        filter_complex,
        "-map",
        "[vout]",
        "-map",
        "0:a",
        "-c:v",
        "libx264",
        "-preset",
        "veryfast",
        "-crf",
        "24",
        "-pix_fmt",
        "yuv420p",
        "-c:a",
        "aac",
        "-b:a",
        "192k",
        "-shortest",
        str(output_mp4),
    ]
    res = await asyncio.to_thread(subprocess.run, cmd, capture_output=True, text=True)
    if res.returncode != 0 or not output_mp4.exists():
        # Fallback without ASS filter if libass is missing in an FFmpeg build
        fallback_filter = (
            f"color=c=0x0E0F1A:s={width}x{height}:r=24[bg];"
            f"[0:a]showwaves=s={width}x150:mode=cline:rate=24:colors=0xFFB84D|0x6C63FF[wave];"
            f"[bg][wave]overlay=0:{wave_y}[vout]"
        )
        fallback_cmd = [
            "ffmpeg",
            "-y",
            "-i",
            str(mixed_audio),
            "-filter_complex",
            fallback_filter,
            "-map",
            "[vout]",
            "-map",
            "0:a",
            "-c:v",
            "libx264",
            "-preset",
            "veryfast",
            "-crf",
            "24",
            "-pix_fmt",
            "yuv420p",
            "-c:a",
            "aac",
            "-b:a",
            "192k",
            "-shortest",
            str(output_mp4),
        ]
        res2 = await asyncio.to_thread(
            subprocess.run, fallback_cmd, capture_output=True, text=True
        )
        if res2.returncode != 0 or not output_mp4.exists():
            raise RuntimeError(f"FFmpeg video export failed: {res2.stderr[-400:]}")
    return output_mp4
