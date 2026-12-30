FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    HOME=/home/user \
    PATH="/home/user/.local/bin:$PATH"

# Install FFmpeg (audio mixing & 9:16 video export) and Khmer fonts for ASS subtitles
RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    fonts-noto-core \
    fonts-khmeros \
    fontconfig \
    && fc-cache -fv \
    && rm -rf /var/lib/apt/lists/*

# Hugging Face Spaces runs Docker containers as non-root UID 1000
RUN useradd -m -u 1000 user

WORKDIR /app

COPY --chown=user:user requirements.txt ./
RUN pip install --upgrade pip && pip install -r requirements.txt

COPY --chown=user:user app ./app
COPY --chown=user:user .env.example ./.env.example

RUN mkdir -p /app/storage && chown -R user:user /app

USER user

EXPOSE 7860

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-7860}"]
