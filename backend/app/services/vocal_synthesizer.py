import asyncio
import subprocess
from abc import ABC, abstractmethod
from pathlib import Path

from app.config import Settings
from app.models.schemas import LyricLine, VoiceStyle

EDGE_KHMER_VOICES = {
    VoiceStyle.FEMALE_KHMER: "km-KH-SreymomNeural",
    VoiceStyle.MALE_KHMER: "km-KH-PisethNeural",
    VoiceStyle.CLONE_ORIGINAL: "km-KH-SreymomNeural",
}


class VocalSynthesizerAdapter(ABC):
    """Modular adapter interface for generating timed Khmer vocal tracks.

    Allows swapping between Edge-TTS neural Khmer voices, dedicated singing models
    (DiffSinger / ACE-Step), or voice cloning (Seed-VC / RVC) without changing
    the API or Flutter app.
    """

    @abstractmethod
    async def synthesize_vocals(
        self,
        lyrics: list[LyricLine],
        voice_style: VoiceStyle,
        duration_sec: float,
        use_singable: bool,
        reference_vocals_wav: Path | None,
        out_dir: Path,
    ) -> Path:
        """Generates a stereo 44.1kHz WAV aligned to lyric timestamps."""


class DemoHarmonicVocalSynthesizer(VocalSynthesizerAdapter):
    """Offline fallback synthesizer that builds a gentle timed melodic vocal guide track."""

    async def synthesize_vocals(
        self,
        lyrics: list[LyricLine],
        voice_style: VoiceStyle,
        duration_sec: float,
        use_singable: bool,
        reference_vocals_wav: Path | None,
        out_dir: Path,
    ) -> Path:
        out_wav = out_dir / "khmer_vocals.wav"
        total = max(duration_sec, 10.0)
        base_freq = 392.0 if voice_style == VoiceStyle.FEMALE_KHMER else 220.0
        # Gentle vibrato melodic vocal guide
        expr = (
            f"0.22*sin(2*PI*({base_freq}+4*sin(2*PI*5.2*t))*t)"
            f"*(0.5+0.5*sin(2*PI*0.35*t))"
        )
        cmd = [
            "ffmpeg",
            "-y",
            "-f",
            "lavfi",
            "-i",
            f"aevalsrc={expr}:s=44100:d={total}",
            "-af",
            "lowpass=f=2200,aecho=0.8:0.85:45:0.28",
            "-ac",
            "2",
            str(out_wav),
        ]
        res = await asyncio.to_thread(
            subprocess.run, cmd, capture_output=True, text=True
        )
        if res.returncode != 0 or not out_wav.exists():
            raise RuntimeError(f"FFmpeg demo vocal synth failed: {res.stderr[-300:]}")
        return out_wav


class EdgeTtsKhmerSynthesizer(VocalSynthesizerAdapter):
    """Synthesizes each Khmer lyric line with Microsoft Edge Neural Khmer TTS
    (km-KH-SreymomNeural / km-KH-PisethNeural), time-stretches each phrase to fit
    its musical slot, applies gentle vocal reverb/EQ, and places lines at exact
    timestamps using FFmpeg.

    Automatically falls back to DemoHarmonicVocalSynthesizer if offline.
    """

    def __init__(self, fallback: VocalSynthesizerAdapter) -> None:
        self.fallback = fallback

    async def synthesize_vocals(
        self,
        lyrics: list[LyricLine],
        voice_style: VoiceStyle,
        duration_sec: float,
        use_singable: bool,
        reference_vocals_wav: Path | None,
        out_dir: Path,
    ) -> Path:
        try:
            import edge_tts
        except ImportError:
            return await self.fallback.synthesize_vocals(
                lyrics, voice_style, duration_sec, use_singable, reference_vocals_wav, out_dir
            )

        voice_name = EDGE_KHMER_VOICES.get(voice_style, "km-KH-SreymomNeural")
        clips_dir = out_dir / "vocal_clips"
        clips_dir.mkdir(parents=True, exist_ok=True)
        out_wav = out_dir / "khmer_vocals.wav"
        total = max(duration_sec, max((line.end_sec for line in lyrics), default=12.0) + 1.0)

        generated_clips: list[tuple[Path, float]] = []
        try:
            for idx, line in enumerate(lyrics):
                text = (line.khmer_singable if use_singable else line.khmer_literal).strip()
                if not text or text.startswith("("):
                    continue
                raw_mp3 = clips_dir / f"line_{idx}.mp3"
                fitted_wav = clips_dir / f"line_{idx}.wav"

                comm = edge_tts.Communicate(text=text, voice=voice_name, rate="+0%")
                await comm.save(str(raw_mp3))

                # Fit phrase nicely into the slot duration using atempo
                slot_dur = max(0.8, line.end_sec - line.start_sec)
                clip_dur = await self._probe_duration(raw_mp3)
                atempo = 1.0
                if clip_dur > 0.2 and slot_dur > 0.5:
                    ratio = clip_dur / slot_dur
                    # Clamp to natural-sounding speed range
                    atempo = min(1.45, max(0.75, ratio))

                fit_cmd = [
                    "ffmpeg",
                    "-y",
                    "-i",
                    str(raw_mp3),
                    "-af",
                    f"atempo={atempo:.3f},highpass=f=120,aecho=0.8:0.88:35:0.22",
                    "-ar",
                    "44100",
                    "-ac",
                    "2",
                    str(fitted_wav),
                ]
                res = await asyncio.to_thread(
                    subprocess.run, fit_cmd, capture_output=True, text=True
                )
                if res.returncode == 0 and fitted_wav.exists():
                    generated_clips.append((fitted_wav, line.start_sec))
        except Exception:
            # Offline or TTS service temporarily unreachable -> clean fallback
            return await self.fallback.synthesize_vocals(
                lyrics, voice_style, duration_sec, use_singable, reference_vocals_wav, out_dir
            )

        if not generated_clips:
            return await self.fallback.synthesize_vocals(
                lyrics, voice_style, duration_sec, use_singable, reference_vocals_wav, out_dir
            )

        # Assemble timed vocal track over a silent base of exact song duration
        cmd = [
            "ffmpeg",
            "-y",
            "-f",
            "lavfi",
            "-i",
            f"anullsrc=channel_layout=stereo:sample_rate=44100:d={total:.2f}",
        ]
        filter_parts: list[str] = []
        mix_inputs = ["[0:a]"]
        for i, (clip_path, start_sec) in enumerate(generated_clips, start=1):
            cmd.extend(["-i", str(clip_path)])
            delay_ms = max(0, int(round(start_sec * 1000)))
            filter_parts.append(f"[{i}:a]adelay={delay_ms}|{delay_ms}[v{i}]")
            mix_inputs.append(f"[v{i}]")

        filter_complex = (
            ";".join(filter_parts)
            + f";{''.join(mix_inputs)}amix=inputs={len(mix_inputs)}:duration=first:normalize=0[out]"
        )
        cmd.extend(
            [
                "-filter_complex",
                filter_complex,
                "-map",
                "[out]",
                "-t",
                f"{total:.2f}",
                "-ar",
                "44100",
                "-ac",
                "2",
                str(out_wav),
            ]
        )
        res = await asyncio.to_thread(
            subprocess.run, cmd, capture_output=True, text=True
        )
        if res.returncode != 0 or not out_wav.exists():
            return await self.fallback.synthesize_vocals(
                lyrics, voice_style, duration_sec, use_singable, reference_vocals_wav, out_dir
            )
        return out_wav

    async def _probe_duration(self, path: Path) -> float:
        cmd = [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            str(path),
        ]
        res = await asyncio.to_thread(
            subprocess.run, cmd, capture_output=True, text=True
        )
        try:
            return float(res.stdout.strip())
        except Exception:
            return 0.0


def get_vocal_synthesizer(settings: Settings) -> VocalSynthesizerAdapter:
    demo_synth = DemoHarmonicVocalSynthesizer()
    if settings.vocal_provider == "demo":
        return demo_synth
    # Default 'auto' / 'edge_tts' / 'replicate' (uses Edge-TTS Khmer neural voices
    # with automatic offline harmonic fallback; plug Replicate Seed-VC/RVC here when configured)
    return EdgeTtsKhmerSynthesizer(fallback=demo_synth)
