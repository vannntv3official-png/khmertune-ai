import asyncio
import subprocess
from abc import ABC, abstractmethod
from pathlib import Path
from typing import Tuple

import httpx

from app.config import Settings


class StemSeparator(ABC):
    @abstractmethod
    async def separate(self, original_wav: Path, out_dir: Path) -> Tuple[Path, Path]:
        """Returns (vocals_wav_path, instrumental_wav_path)."""


class DemoFFmpegStemSeparator(StemSeparator):
    """Fast local stem approximation using FFmpeg stereo/frequency processing.

    - Instrumental: phase-cancellation (OOPS / center-removal) to attenuate center vocals
      while keeping stereo music intact.
    - Vocals: mid-channel bandpass (250Hz-4200Hz) isolating vocal presence.
    """

    async def separate(self, original_wav: Path, out_dir: Path) -> Tuple[Path, Path]:
        vocals_wav = out_dir / "vocals.wav"
        instrumental_wav = out_dir / "instrumental.wav"

        # Karaoke center-removal approximation for instrumental
        inst_cmd = [
            "ffmpeg",
            "-y",
            "-i",
            str(original_wav),
            "-af",
            "stereotools=mlev=0.18:slev=1.15,lowshelf=g=2:f=120",
            str(instrumental_wav),
        ]
        # Mid-channel vocal band extraction
        vox_cmd = [
            "ffmpeg",
            "-y",
            "-i",
            str(original_wav),
            "-af",
            "pan=mono|c0=0.5*c0+0.5*c1,highpass=f=220,lowpass=f=4500",
            "-ac",
            "2",
            str(vocals_wav),
        ]

        res_inst = await asyncio.to_thread(
            subprocess.run, inst_cmd, capture_output=True, text=True
        )
        res_vox = await asyncio.to_thread(
            subprocess.run, vox_cmd, capture_output=True, text=True
        )

        if res_inst.returncode != 0 or not instrumental_wav.exists():
            raise RuntimeError(f"FFmpeg instrumental filter failed: {res_inst.stderr[-300:]}")
        if res_vox.returncode != 0 or not vocals_wav.exists():
            raise RuntimeError(f"FFmpeg vocal filter failed: {res_vox.stderr[-300:]}")

        return vocals_wav, instrumental_wav


class ReplicateDemucsSeparator(StemSeparator):
    """Production stem separation via Replicate Demucs (HTDemucs) API."""

    def __init__(self, settings: Settings) -> None:
        self.settings = settings

    async def separate(self, original_wav: Path, out_dir: Path) -> Tuple[Path, Path]:
        import base64

        vocals_wav = out_dir / "vocals.wav"
        instrumental_wav = out_dir / "instrumental.wav"

        audio_b64 = base64.b64encode(original_wav.read_bytes()).decode("ascii")
        data_uri = f"data:audio/wav;base64,{audio_b64}"

        version_hash = self.settings.replicate_demucs_version.split(":")[-1]
        headers = {
            "Authorization": f"Bearer {self.settings.replicate_api_token}",
            "Content-Type": "application/json",
            "Prefer": "wait=60",
        }
        payload = {
            "version": version_hash,
            "input": {
                "audio": data_uri,
                "stem": "vocals",
                "output_format": "wav",
            },
        }

        async with httpx.AsyncClient(timeout=300.0) as client:
            resp = await client.post(
                "https://api.replicate.com/v1/predictions",
                headers=headers,
                json=payload,
            )
            resp.raise_for_status()
            prediction = resp.json()

            # Poll if not finished yet
            while prediction.get("status") in {"starting", "processing"}:
                await asyncio.sleep(3.0)
                poll_resp = await client.get(
                    prediction["urls"]["get"],
                    headers=headers,
                )
                poll_resp.raise_for_status()
                prediction = poll_resp.json()

            if prediction.get("status") != "succeeded":
                raise RuntimeError(
                    f"Replicate Demucs failed: {prediction.get('error', 'unknown error')}"
                )

            output = prediction.get("output") or {}
            vocals_url = output.get("vocals")
            inst_url = output.get("no_vocals") or output.get("other")
            if not vocals_url or not inst_url:
                raise RuntimeError(f"Unexpected Demucs output keys: {list(output.keys())}")

            v_resp = await client.get(vocals_url)
            v_resp.raise_for_status()
            vocals_wav.write_bytes(v_resp.content)

            i_resp = await client.get(inst_url)
            i_resp.raise_for_status()
            instrumental_wav.write_bytes(i_resp.content)

        return vocals_wav, instrumental_wav


def get_stem_separator(settings: Settings) -> StemSeparator:
    if settings.effective_replicate_live:
        return ReplicateDemucsSeparator(settings)
    return DemoFFmpegStemSeparator()
