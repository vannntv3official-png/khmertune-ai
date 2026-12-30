import json
import shutil
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

from app.config import Settings
from app.models.schemas import SongProject, UserProfile


class ProjectStorage:
    """Persists song metadata, user credits, and media files locally.

    When Firebase is enabled in configuration, metadata writes are also
    mirrored to Cloud Firestore (best-effort) so Flutter clients can read
    cloud history seamlessly.
    """

    def __init__(self, settings: Settings) -> None:
        self.settings = settings
        self.root = settings.storage_dir.resolve()
        self.songs_dir = self.root / "songs"
        self.users_dir = self.root / "users"
        self.songs_dir.mkdir(parents=True, exist_ok=True)
        self.users_dir.mkdir(parents=True, exist_ok=True)
        self._firestore = self._init_firestore()

    def _init_firestore(self):
        if not self.settings.firebase_enabled or not self.settings.firebase_credentials_path:
            return None
        try:
            import firebase_admin
            from firebase_admin import credentials, firestore

            if not firebase_admin._apps:
                cred = credentials.Certificate(self.settings.firebase_credentials_path)
                firebase_admin.initialize_app(
                    cred,
                    {"storageBucket": self.settings.firebase_storage_bucket}
                    if self.settings.firebase_storage_bucket
                    else None,
                )
            return firestore.client()
        except Exception:
            return None

    def song_dir(self, song_id: str) -> Path:
        path = self.songs_dir / song_id
        path.mkdir(parents=True, exist_ok=True)
        return path

    def media_url(self, song_id: str, filename: str) -> str:
        return f"/media/songs/{song_id}/{filename}"

    def save_song(self, song: SongProject) -> SongProject:
        song.updated_at = datetime.now(timezone.utc)
        meta_path = self.song_dir(song.id) / "project.json"
        meta_path.write_text(song.model_dump_json(indent=2), encoding="utf-8")

        if self._firestore is not None:
            try:
                self._firestore.collection("songs").document(song.id).set(
                    json.loads(song.model_dump_json())
                )
            except Exception:
                pass
        return song

    def get_song(self, song_id: str) -> Optional[SongProject]:
        meta_path = self.songs_dir / song_id / "project.json"
        if not meta_path.exists():
            return None
        return SongProject.model_validate_json(meta_path.read_text(encoding="utf-8"))

    def list_songs(self, user_id: str) -> list[SongProject]:
        songs: list[SongProject] = []
        if not self.songs_dir.exists():
            return songs
        for item in self.songs_dir.iterdir():
            meta_path = item / "project.json"
            if meta_path.exists():
                try:
                    song = SongProject.model_validate_json(
                        meta_path.read_text(encoding="utf-8")
                    )
                    if song.user_id == user_id:
                        songs.append(song)
                except Exception:
                    continue
        songs.sort(key=lambda s: s.created_at, reverse=True)
        return songs

    def delete_song(self, song_id: str, user_id: str) -> bool:
        song = self.get_song(song_id)
        if song is None or song.user_id != user_id:
            return False
        folder = self.songs_dir / song_id
        if folder.exists():
            shutil.rmtree(folder, ignore_errors=True)
        if self._firestore is not None:
            try:
                self._firestore.collection("songs").document(song_id).delete()
            except Exception:
                pass
        return True

    def get_or_create_user(
        self,
        user_id: str,
        email: Optional[str] = None,
        display_name: Optional[str] = None,
        is_demo_user: bool = True,
    ) -> UserProfile:
        safe_id = "".join(c for c in user_id if c.isalnum() or c in ("-", "_")) or "demo_user"
        user_path = self.users_dir / f"{safe_id}.json"
        if user_path.exists():
            profile = UserProfile.model_validate_json(
                user_path.read_text(encoding="utf-8")
            )
            updated = False
            if email and profile.email != email:
                profile.email = email
                updated = True
            if display_name and profile.display_name != display_name:
                profile.display_name = display_name
                updated = True
            if updated:
                self.save_user(profile)
            return profile

        profile = UserProfile(
            user_id=safe_id,
            email=email,
            display_name=display_name or ("Demo Creator" if is_demo_user else "KhmerTune User"),
            credits=self.settings.initial_free_credits,
            is_demo_user=is_demo_user,
            transactions=[],
        )
        return self.save_user(profile)

    def save_user(self, profile: UserProfile) -> UserProfile:
        user_path = self.users_dir / f"{profile.user_id}.json"
        user_path.write_text(profile.model_dump_json(indent=2), encoding="utf-8")
        if self._firestore is not None:
            try:
                self._firestore.collection("users").document(profile.user_id).set(
                    json.loads(profile.model_dump_json())
                )
            except Exception:
                pass
        return profile
