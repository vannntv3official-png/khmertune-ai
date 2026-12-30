"""One-command deploy script for KhmerTune AI Backend -> Hugging Face Spaces (Docker).

Usage:
    $env:HF_TOKEN="hf_xxxxxxxxxxxx"
    .\.venv\Scripts\python.exe deploy_hf.py --space-name khmertune-ai-backend
"""

import argparse
import os
import sys
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser(description="Deploy KhmerTune AI backend to Hugging Face Spaces")
    parser.add_argument(
        "--space-name",
        default="khmertune-ai-backend",
        help="Name of the Hugging Face Space to create/update (default: khmertune-ai-backend)",
    )
    parser.add_argument(
        "--private",
        action="store_true",
        help="Create the Space as private (note: public Spaces work without auth headers from Flutter)",
    )
    parser.add_argument(
        "--token",
        default=os.environ.get("HF_TOKEN", "").strip(),
        help="Hugging Face Write Access Token (or set HF_TOKEN env var)",
    )
    args = parser.parse_args()

    try:
        from huggingface_hub import HfApi
    except ImportError:
        print("Installing huggingface_hub is required: pip install huggingface_hub")
        sys.exit(1)

    token = args.token or None
    api = HfApi(token=token)

    try:
        user_info = api.whoami()
    except Exception as exc:
        print(f"Not authenticated with Hugging Face: {exc}")
        print("Please set HF_TOKEN or run `hf auth login` with a Write token from https://huggingface.co/settings/tokens")
        sys.exit(1)

    username = user_info["name"]
    repo_id = f"{username}/{args.space_name}"
    print(f"Authenticated as: {username}")
    print(f"Creating/ensuring Docker Space: {repo_id} ...")

    api.create_repo(
        repo_id=repo_id,
        repo_type="space",
        space_sdk="docker",
        private=args.private,
        exist_ok=True,
    )

    backend_root = Path(__file__).resolve().parent
    print(f"Uploading backend files from {backend_root} ...")
    api.upload_folder(
        folder_path=str(backend_root),
        repo_id=repo_id,
        repo_type="space",
        ignore_patterns=[
            ".venv/**",
            "__pycache__/**",
            "**/__pycache__/**",
            ".pytest_cache/**",
            "storage/**",
            ".env",
            "tests/**",
            "deploy_hf.py",
            "railway.json",
            "*.pyc",
        ],
        commit_message="Deploy KhmerTune AI FastAPI + FFmpeg backend",
    )

    direct_url = f"https://{username.lower()}-{args.space_name.lower().replace('_', '-')}.hf.space"
    space_url = f"https://huggingface.co/spaces/{repo_id}"
    print("\nDeployment uploaded successfully!")
    print(f"Space Page : {space_url}")
    print(f"Direct API : {direct_url}")
    print(f"Health URL : {direct_url}/api/health")
    print(f"Docs URL   : {direct_url}/docs")


if __name__ == "__main__":
    main()
