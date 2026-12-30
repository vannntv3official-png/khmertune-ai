import math
import struct
import wave
from pathlib import Path

from fastapi.testclient import TestClient

from app.config import get_settings
from app.main import create_app


def _make_wav_bytes(duration_sec: float = 2.0, sample_rate: int = 16000) -> bytes:
    """Generates a valid stereo WAV byte buffer for upload testing."""
    import io

    buf = io.BytesIO()
    n_frames = int(duration_sec * sample_rate)
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        frames = bytearray()
        for i in range(n_frames):
            val = int(12000 * math.sin(2 * math.pi * 440.0 * i / sample_rate))
            frames.extend(struct.pack("<hh", val, val))
        wf.writeframes(bytes(frames))
    return buf.getvalue()


def test_full_demo_song_pipeline(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("APP_MODE", "demo")
    monkeypatch.setenv("VOCAL_PROVIDER", "demo")
    monkeypatch.setenv("STORAGE_DIR", str(tmp_path / "storage"))
    get_settings.cache_clear()

    app = create_app()
    client = TestClient(app)
    headers = {"X-Demo-User": "pytest_creator"}

    # 1. Health check
    res = client.get("/api/health")
    assert res.status_code == 200
    health = res.json()
    assert health["status"] == "ok"
    assert health["mode"] == "demo"
    assert health["ffmpeg_available"] is True

    # 2. User profile & initial free credits
    me_res = client.get("/api/me", headers=headers)
    assert me_res.status_code == 200
    assert me_res.json()["credits"] == 50

    # 3. Upload a song -> triggers Stage 1 (Normalize + FFmpeg Stems + Demo Khmer Lyrics)
    wav_bytes = _make_wav_bytes(duration_sec=2.0)
    up_res = client.post(
        "/api/songs/upload",
        headers=headers,
        files={"file": ("test_ballad.wav", wav_bytes, "audio/wav")},
        data={"title": "Midnight Star", "artist": "Test Singer"},
    )
    assert up_res.status_code == 201
    song_id = up_res.json()["id"]

    # TestClient runs FastAPI BackgroundTasks synchronously before returning
    detail_res = client.get(f"/api/songs/{song_id}", headers=headers)
    assert detail_res.status_code == 200
    song = detail_res.json()
    assert song["status"] == "lyrics_ready"
    assert len(song["lyrics"]) >= 4
    assert song["tracks"]["instrumental_url"].endswith("instrumental.wav")
    assert song["tracks"]["vocals_url"].endswith("vocals.wav")

    # 4. Edit Khmer singable lyrics
    edited_lyrics = song["lyrics"]
    edited_lyrics[0]["khmer_singable"] = "ក្រោមមេឃផ្កាយរះសែនស្រស់ស្អាត"
    edit_res = client.put(
        f"/api/songs/{song_id}/lyrics",
        headers=headers,
        json={"lyrics": edited_lyrics},
    )
    assert edit_res.status_code == 200
    assert edit_res.json()["lyrics"][0]["khmer_singable"] == "ក្រោមមេឃផ្កាយរះសែនស្រស់ស្អាត"

    # 5. Generate Stage 2 AI Khmer Cover
    cover_res = client.post(
        f"/api/songs/{song_id}/generate-cover",
        headers=headers,
        json={
            "voice_style": "female_khmer",
            "use_singable_lyrics": True,
            "vocal_gain_db": 0.0,
            "instrumental_gain_db": -1.5,
        },
    )
    assert cover_res.status_code == 200

    completed = client.get(f"/api/songs/{song_id}", headers=headers).json()
    assert completed["status"] == "completed"
    assert completed["tracks"]["khmer_vocal_url"].endswith("khmer_vocals.wav")
    assert completed["tracks"]["khmer_mix_url"].endswith("khmer_cover_mix.mp3")

    # 6. Export custom MP3 mix (Karaoke / custom balance)
    mp3_res = client.post(
        f"/api/songs/{song_id}/export/mp3",
        headers=headers,
        json={
            "original_vocal_volume": 0.0,
            "khmer_vocal_volume": 1.0,
            "instrumental_volume": 0.85,
        },
    )
    assert mp3_res.status_code == 200
    assert mp3_res.json()["tracks"]["exported_mp3_url"].endswith("exported_mix.mp3")

    # 7. Export 9:16 vertical lyric video MP4
    vid_res = client.post(
        f"/api/songs/{song_id}/export/video",
        headers=headers,
        json={
            "aspect_ratio": "9:16",
            "lyric_mode": "singable",
            "show_original_lyrics": True,
        },
    )
    assert vid_res.status_code == 200
    video_url = vid_res.json()["tracks"]["exported_video_url"]
    assert video_url.endswith("khmertune_lyric_video.mp4")

    # Verify media is downloadable via static mount
    dl_res = client.get(video_url)
    assert dl_res.status_code == 200
    assert len(dl_res.content) > 1024

    # 8. Check remaining credits (50 - 5 translate - 15 cover - 5 video = 25)
    me_after = client.get("/api/me", headers=headers).json()
    assert me_after["credits"] == 25

    # 9. Demo credit top-up
    topup_res = client.post(
        "/api/credits/topup-intent",
        headers=headers,
        json={"package_id": "starter_50", "payment_method": "demo_bonus"},
    )
    assert topup_res.status_code == 200
    assert topup_res.json()["new_balance"] == 75

    # 10. BYOK X-Gemini-Api-Key header switches health status to live without persisting secrets
    byok_health = client.get(
        "/api/health",
        headers={"X-Gemini-Api-Key": "AIzaFakeTestKey123"},
    )
    assert byok_health.status_code == 200
    assert byok_health.json()["providers"]["gemini_live"] is True
    assert byok_health.json()["providers"]["gemini_source"] == "app_key"

    empty_key_test = client.post("/api/ai/test-key")
    assert empty_key_test.status_code == 200
    assert empty_key_test.json()["valid"] is False
