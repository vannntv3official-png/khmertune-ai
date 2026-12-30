from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles

from app.config import get_settings
from app.routers import auth, health, songs


def create_app() -> FastAPI:
    settings = get_settings()
    settings.storage_dir.mkdir(parents=True, exist_ok=True)

    app = FastAPI(
        title=settings.app_name,
        version=settings.app_version,
        description="Modular AI backend for converting foreign songs into Khmer lyrics, karaoke stems, AI Khmer vocal covers, and vertical TikTok/Reels lyric videos.",
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @app.get("/", response_class=HTMLResponse, include_in_schema=False)
    def root_status() -> str:
        return f"""<!DOCTYPE html>
<html lang="km">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>{settings.app_name}</title>
  <style>
    body {{
      margin: 0; font-family: system-ui, -apple-system, sans-serif;
      background: #0A0C16; color: #F5F7FF; display: grid; place-items: center;
      min-height: 100vh; padding: 24px;
    }}
    .card {{
      max-width: 560px; width: 100%; background: #131728;
      border: 1px solid #28304D; border-radius: 20px; padding: 28px;
      box-shadow: 0 20px 50px rgba(0,0,0,0.45);
    }}
    h1 {{ margin: 0 0 8px; color: #FFB84D; font-size: 26px; }}
    p {{ color: #9EA8C7; line-height: 1.6; }}
    .badge {{
      display: inline-block; padding: 4px 12px; border-radius: 999px;
      background: rgba(45, 226, 196, 0.16); color: #2DE2C4; font-weight: 600; font-size: 13px;
    }}
    .links {{ display: flex; gap: 12px; margin-top: 20px; flex-wrap: wrap; }}
    a {{
      text-decoration: none; padding: 10px 16px; border-radius: 12px; font-weight: 600;
      background: #FFB84D; color: #14110B;
    }}
    a.secondary {{ background: #1B2036; color: #F5F7FF; border: 1px solid #28304D; }}
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">● Online • Mode: {settings.app_mode.upper()}</span>
    <h1>🎵 {settings.app_name}</h1>
    <p>Backend API សម្រាប់បំលែងបទចម្រៀងអន្តរជាតិទៅជាភាសាខ្មែរ (Synced Lyrics, Karaoke Stems, AI Khmer Vocal Cover & 9:16 Lyric Video) កំពុងដំណើរការធម្មតា!</p>
    <div class="links">
      <a href="/docs">Open Swagger API Docs</a>
      <a class="secondary" href="/api/health">Health JSON</a>
    </div>
  </div>
</body>
</html>"""

    app.include_router(health.router)
    app.include_router(auth.router)
    app.include_router(songs.router)

    app.mount(
        "/media",
        StaticFiles(directory=str(settings.storage_dir.resolve())),
        name="media",
    )

    return app


app = create_app()
