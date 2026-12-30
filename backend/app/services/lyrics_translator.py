import asyncio
import json
from abc import ABC, abstractmethod
from pathlib import Path
from typing import Tuple

from app.config import Settings
from app.models.schemas import LyricLine


class LyricsTranslator(ABC):
    @abstractmethod
    async def transcribe_and_translate(
        self,
        vocals_wav: Path,
        duration_sec: float,
    ) -> Tuple[str, list[LyricLine]]:
        """Returns (detected_language, synced_lyric_lines)."""


class DemoLyricsTranslator(LyricsTranslator):
    """Produces realistic synced bilingual lyrics scaled to the actual audio duration."""

    SAMPLE_LINES = [
        (
            "Under the starlit midnight sky, I hear your voice again",
            "នៅក្រោមមេឃរាត្រីពេញដោយផ្កាយ ខ្ញុំឮសំឡេងអ្នកម្តងទៀត",
            "ក្រោមមេឃផ្កាយរះរាត្រីស្ងាត់ ឮសំឡេងស្នេហ៍ហៅរកបង",
            14,
        ),
        (
            "Soft winds are carrying memories across the quiet sea",
            "ខ្យល់បក់ស្រាលៗកំពុងនាំយកអនុស្សាវរីយ៍ឆ្លងកាត់សមុទ្រស្ងប់ស្ងាត់",
            "ខ្យល់បក់រសាត់នាំអនុស្សា ឆ្លងសមុទ្រថ្លាដល់បេះដូង",
            14,
        ),
        (
            "Every heartbeat calls your name into the fading night",
            "រាល់ចង្វាក់បេះដូងកំពុងហៅឈ្មោះអ្នកចូលទៅក្នុងរាត្រីដែលជិតរលត់",
            "បេះដូងលោតញាប់ហៅឈ្មោះអូន កណ្តាលរាត្រីស្ងាត់ឈឹងសូន្យ",
            14,
        ),
        (
            "Hold my hand and stay with me until the morning light",
            "សូមកាន់ដៃខ្ញុំហើយនៅជាមួយខ្ញុំរហូតដល់ពន្លឺព្រឹកព្រលឹម",
            "សូមអូនកាន់ដៃនៅក្បែរប្រាណ ដល់ពេលព្រឹកព្រាងពន្លឺចាំង",
            14,
        ),
        (
            "Even if the miles divide our worlds so far apart",
            "ទោះបីចម្ងាយផ្លូវបំបែកពិភពលោករបស់យើងឱ្យឆ្ងាយពីគ្នាក៏ដោយ",
            "ទោះផ្លូវឆ្ងាយដាច់ពីភ្នែកបង ក៏មិនអាចរំលងស្នេហាស្មោះ",
            14,
        ),
        (
            "Our melody will live forever deep inside my heart",
            "បទភ្លេងរបស់យើងនឹងរស់នៅជារៀងរហូតជ្រៅក្នុងបេះដូងខ្ញុំ",
            "បទភ្លេងស្នេហ៍យើងដក់ជាប់ចិត្ត រស់នៅជានិច្ចគ្មានថ្ងៃរលាយ",
            15,
        ),
    ]

    async def transcribe_and_translate(
        self,
        vocals_wav: Path,
        duration_sec: float,
    ) -> Tuple[str, list[LyricLine]]:
        await asyncio.sleep(0.35)
        total = max(duration_sec, 18.0)
        count = len(self.SAMPLE_LINES)
        lead_in = min(1.5, total * 0.08)
        usable = max(total - lead_in - 0.8, 12.0)
        step = usable / count

        lines: list[LyricLine] = []
        for idx, (orig, literal, singable, syllables) in enumerate(self.SAMPLE_LINES):
            start = round(lead_in + idx * step, 2)
            end = round(min(total, start + step * 0.92), 2)
            lines.append(
                LyricLine(
                    id=f"line_{idx + 1}",
                    start_sec=start,
                    end_sec=end,
                    original_text=orig,
                    khmer_literal=literal,
                    khmer_singable=singable,
                    syllable_count=syllables,
                )
            )
        return "English (Demo)", lines


def parse_api_keys(raw_keys: str | None) -> list[str]:
    if not raw_keys:
        return []
    normalized = raw_keys.replace("\n", ",")
    return list(dict.fromkeys(k.strip() for k in normalized.split(",") if k.strip()))


async def test_gemini_api_key(raw_keys: str, model: str) -> dict:
    """Tests one or more comma-separated Gemini/Vertex Express keys without logging them."""
    keys = parse_api_keys(raw_keys)
    if not keys:
        return {
            "valid": False,
            "provider": "none",
            "message": "សូមបញ្ចូល Gemini API Key ជាមុនសិន។",
        }

    def _probe() -> dict:
        from google import genai

        last_err = ""
        for idx, key in enumerate(keys, start=1):
            is_vertex = key.startswith("AQ.")
            provider = "vertex_express" if is_vertex else "ai_studio"
            try:
                client = (
                    genai.Client(vertexai=True, api_key=key)
                    if is_vertex
                    else genai.Client(api_key=key)
                )
                resp = client.models.generate_content(
                    model=model,
                    contents="Reply with OK only.",
                )
                _ = resp.text
                return {
                    "valid": True,
                    "provider": provider,
                    "working_key_index": idx,
                    "total_keys": len(keys),
                    "message": f"Key ដំណើរការល្អ! ({provider} • Key #{idx}/{len(keys)})",
                }
            except Exception as exc:
                last_err = str(exc)
                continue

        return {
            "valid": False,
            "provider": "vertex_express" if keys[0].startswith("AQ.") else "ai_studio",
            "total_keys": len(keys),
            "message": f"API Key មិនដំណើរការ៖ {last_err[:220]}",
        }

    return await asyncio.to_thread(_probe)


class GeminiLyricsTranslator(LyricsTranslator):
    """Uses Gemini Multimodal Audio API to transcribe and adapt songs into singable Khmer.

    Supports both:
    - Google AI Studio keys (`AIza...`)
    - Google Cloud Vertex AI Express Mode keys (`AQ....`)
    - Multiple comma-separated keys with automatic rotation/failover.
    """

    PROMPT = """You are an expert Khmer songwriter, translator, and music timing analyst.
Listen carefully to the provided vocal audio track.
1. Detect the source language of the song.
2. Transcribe every sung phrase with accurate start_sec and end_sec timestamps (in seconds).
3. For each phrase, provide TWO Khmer translations:
   - "khmer_literal": Natural, accurate meaning translation in Khmer Unicode.
   - "khmer_singable": Poetic, rhythmic Khmer lyrics adapted specifically to be SUNG to the exact melody and rhythm of the original phrase (match syllable count, emotional tone, phrasing, and gentle Khmer rhyme where musical).
4. Provide "syllable_count": approximate syllable count of khmer_singable.

Return strictly valid JSON with this schema:
{
  "source_language": "string",
  "lines": [
    {
      "start_sec": 0.0,
      "end_sec": 4.2,
      "original_text": "string",
      "khmer_literal": "string",
      "khmer_singable": "string",
      "syllable_count": 10
    }
  ]
}
"""

    def __init__(self, settings: Settings, api_key_override: str | None = None) -> None:
        self.settings = settings
        self.api_key_override = api_key_override

    def _prepare_compact_mp3(self, vocals_wav: Path) -> tuple[bytes, str]:
        """Compresses vocals WAV to compact 64kbps mono MP3 for fast inline upload."""
        import subprocess

        compact_mp3 = vocals_wav.parent / "vocals_for_ai.mp3"
        cmd = [
            "ffmpeg",
            "-y",
            "-i",
            str(vocals_wav),
            "-ac",
            "1",
            "-ar",
            "22050",
            "-b:a",
            "64k",
            str(compact_mp3),
        ]
        res = subprocess.run(cmd, capture_output=True, text=True)
        if res.returncode == 0 and compact_mp3.exists():
            return compact_mp3.read_bytes(), "audio/mp3"
        return vocals_wav.read_bytes(), "audio/wav"

    async def transcribe_and_translate(
        self,
        vocals_wav: Path,
        duration_sec: float,
    ) -> Tuple[str, list[LyricLine]]:
        def _call_gemini() -> dict:
            from google import genai
            from google.genai import types

            keys = parse_api_keys(self.api_key_override) or self.settings.gemini_api_keys
            if not keys:
                raise RuntimeError("No GEMINI_API_KEY configured.")

            audio_bytes, mime_type = self._prepare_compact_mp3(vocals_wav)
            last_error: Exception | None = None

            for key in keys:
                is_vertex_express = key.startswith("AQ.")
                try:
                    client = (
                        genai.Client(vertexai=True, api_key=key)
                        if is_vertex_express
                        else genai.Client(api_key=key)
                    )
                    contents = [
                        types.Part.from_bytes(data=audio_bytes, mime_type=mime_type),
                        self.PROMPT,
                    ]
                    response = client.models.generate_content(
                        model=self.settings.gemini_model,
                        contents=contents,
                        config=types.GenerateContentConfig(
                            response_mime_type="application/json",
                            temperature=0.4,
                        ),
                    )
                    return json.loads(response.text)
                except Exception as exc:
                    last_error = exc
                    continue

            raise RuntimeError(f"All Gemini API keys failed. Last error: {last_error}")

        data = await asyncio.to_thread(_call_gemini)
        source_lang = str(data.get("source_language") or "Auto")
        raw_lines = data.get("lines") or []
        lines: list[LyricLine] = []
        for idx, item in enumerate(raw_lines):
            start_s = max(0.0, float(item.get("start_sec", 0.0)))
            end_s = max(start_s + 0.3, float(item.get("end_sec", start_s + 3.0)))
            lines.append(
                LyricLine(
                    id=f"line_{idx + 1}",
                    start_sec=round(start_s, 2),
                    end_sec=round(min(end_s, max(duration_sec, end_s)), 2),
                    original_text=str(item.get("original_text", "")).strip(),
                    khmer_literal=str(item.get("khmer_literal", "")).strip(),
                    khmer_singable=str(item.get("khmer_singable", "")).strip(),
                    syllable_count=int(item.get("syllable_count", 0) or 0),
                )
            )
        if not lines:
            # Fallback if instrumental-only track returned empty lines
            return source_lang, [
                LyricLine(
                    id="line_1",
                    start_sec=0.0,
                    end_sec=round(max(duration_sec, 5.0), 2),
                    original_text="(Instrumental / No vocals detected)",
                    khmer_literal="(ភ្លេងសុទ្ធ មិនមានសំឡេងច្រៀង)",
                    khmer_singable="(ភ្លេងសុទ្ធ — អាចបញ្ចូលទំនុកច្រៀងខ្មែរផ្ទាល់ខ្លួនបាន)",
                    syllable_count=0,
                )
            ]
        return source_lang, lines


def get_lyrics_translator(
    settings: Settings,
    api_key_override: str | None = None,
) -> LyricsTranslator:
    if parse_api_keys(api_key_override):
        return GeminiLyricsTranslator(settings, api_key_override=api_key_override)
    if settings.effective_gemini_live:
        return GeminiLyricsTranslator(settings)
    return DemoLyricsTranslator()
