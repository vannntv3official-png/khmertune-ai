# KhmerTune AI (`com.khmertune.app`)

កម្មវិធីទូរស័ព្ទ **KhmerTune AI** សម្រាប់បំលែងបទចម្រៀងពីភាសាបរទេសទៅជាភាសាខ្មែរដោយប្រើ AI — គាំទ្រទាំង **ទំនុកច្រៀង Sync តាមភ្លេង (ន័យដើម + កំណាព្យត្រូវចង្វាក់)**, **Karaoke Mixer**, **AI Khmer Vocal Cover**, និង **Export វីដេអូទំនុកច្រៀង 9:16 (TikTok / Reels)**។

## រចនាសម្ព័ន្ធគម្រោង (Monorepo Structure)

- `backend/` — **Python FastAPI AI Pipeline**
  - Upload audio (`MP3/M4A/WAV`) & YouTube/TikTok link ingest (`yt-dlp` + `FFmpeg`)
  - Modular Stem Separation (`Replicate Demucs` / local `FFmpeg` fallback)
  - `Gemini 2.5 Flash` audio transcription + dual Khmer translation (Literal + Singable Poetic Khmer)
  - Pluggable `VocalSynthesizerAdapter` (Khmer neural voices via `edge-tts` synced to timestamps, ready for Replicate voice-clone/singing models, plus offline Demo mode)
  - `FFmpeg` custom MP3 mixer & 9:16 vertical lyric video MP4 exporter
  - Firebase Auth + Credit Ledger (ready for ABA KHQR / Google Play Billing)
- `mobile/` — **Flutter Mobile App (Android & iOS)**
  - Clean layered architecture (`lib/domain`, `lib/data`, `lib/ui`)
  - Dark Music Studio theme with `Kantumruy Pro` Khmer typography
  - Khmer-first UI + instant English toggle (`ខ្មែរ / EN`)
  - Dual-language synced Karaoke player + 3-stem volume mixer (`just_audio`)
  - Interactive Khmer Lyrics Editor & Voice selector (`Female / Male / Voice Clone`)
  - Account, Credits & Server settings screen

## វិធីរត់សាកល្បង (Quick Start)

### 1. ចាប់ផ្តើម Backend Server (Terminal 1)
```powershell
cd backend
.\.venv\Scripts\Activate.ps1
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```
> តាមលំនាំដើម `.env` ដំណើរការជា **Demo Mode** (`APP_MODE=demo`) ដែលអាចសាកល្បងលំហូរទាំងមូលបានភ្លាមៗដោយមិនទាន់ត្រូវការ API Key។ ដើម្បីប្រើ AI ផ្ទាល់ សូមកែ `.env` ដាក់ `APP_MODE=live`, `GEMINI_API_KEY=...`, និង `REPLICATE_API_TOKEN=...`។

### 2. ចាប់ផ្តើម Flutter App (Terminal 2)
```powershell
cd mobile
flutter run
```
- Android Emulator ភ្ជាប់ទៅ Backend ដោយស្វ័យប្រវត្តិនៅ `http://10.0.2.2:8000`
- បើរត់លើទូរស័ព្ទពិត សូមចូលទៅផ្ទាំង **គណនី & Credit** ក្នុង App ហើយប្តូរ `FastAPI Backend URL` ទៅ IP Wi-Fi របស់កុំព្យូទ័រ (ឧ. `http://192.168.1.10:8000`)

### 3. ភ្ជាប់ Firebase Auth & Firestore (ពេលត្រៀមដាក់ Production)
1. ដាក់ `google-services.json` ក្នុង `mobile/android/app/` (ឬរត់ `flutterfire configure`)
2. ដំឡើង `pip install -r backend/requirements-firebase.txt` និងកំណត់ `FIREBASE_ENABLED=true` + `FIREBASE_CREDENTIALS_PATH=...` ក្នុង `backend/.env`
