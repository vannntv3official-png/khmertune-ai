---
title: KhmerTune AI Backend
emoji: 🎵
colorFrom: indigo
colorTo: yellow
sdk: docker
app_port: 7860
pinned: false
short_description: AI backend converting songs into synced Khmer lyrics, karaoke stems & AI vocal covers
---

# KhmerTune AI — Python FastAPI Backend

Modular AI pipeline for **KhmerTune AI** running on **Hugging Face Spaces (Docker — 2 vCPU, 16 GB RAM)**:
1. **Ingest:** Upload audio (`MP3/M4A/WAV`) or fetch from YouTube/TikTok link (`yt-dlp` + `FFmpeg`)
2. **Stage 1 (Fast Lyrics):** Vocal/Instrumental separation (`Demucs` via Replicate or FFmpeg local fallback) + `Gemini 2.5 Flash` audio transcription & dual Khmer translation (Literal + Singable Poetic Khmer)
3. **Stage 2 (AI Khmer Cover):** Modular `VocalSynthesizerAdapter` (Khmer neural voices via `edge-tts` synced per lyric timestamp, pluggable for Replicate voice-clone/singing models, plus offline Demo fallback) + `FFmpeg` remix
4. **Export:** Custom multi-track MP3 mix & 9:16 TikTok/Reels lyric video (`MP4`) with Khmer subtitles & audio waveform
5. **Auth & Credits:** Firebase Admin ID token verification (with Demo Guest mode) + Credit Ledger ready for ABA KHQR / Google Play Billing

## Environment Variables (Hugging Face Space → Settings → Variables & Secrets)

By default the Space runs in **Demo Mode** (`APP_MODE=demo`) so you can test immediately. To enable Live AI:
- `APP_MODE` = `live` (Variable)
- `GEMINI_API_KEY` = your Google Gemini API key (Secret)
- `REPLICATE_API_TOKEN` = your Replicate token for Demucs stem separation (Secret, optional)
- `VOCAL_PROVIDER` = `auto` (Variable)

## Endpoints
- Health Check: `/api/health`
- Interactive Swagger API Docs: `/docs`
