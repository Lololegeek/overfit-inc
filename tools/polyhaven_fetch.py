"""Télécharge un asset Poly Haven (CC0) dans le cache local art/_downloads/.

Usage :
    python tools/polyhaven_fetch.py model metal_office_desk [--res 1k]
    python tools/polyhaven_fetch.py texture concrete_floor_worn_001 [--res 1k]

Modèle  : glTF + .bin + textures dans art/_downloads/models/<id>/
Texture : couleur, normale (OpenGL), rugosité, AO dans art/_downloads/textures/<id>/
Le cache n'est pas versionné : seuls les .glb finaux vont dans assets/.
"""

from __future__ import annotations

import argparse
import json
import sys
import urllib.request
from pathlib import Path

API = "https://api.polyhaven.com"
USER_AGENT = "overfit-inc-asset-pipeline"
ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "art" / "_downloads"
TEXTURE_MAPS = {"Diffuse": "diffuse", "nor_gl": "normal", "Rough": "roughness", "AO": "ao"}


def fetch_json(url: str) -> dict:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def download(url: str, destination: Path) -> None:
    if destination.exists():
        return
    destination.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=120) as response:
        destination.write_bytes(response.read())


def fetch_model(asset_id: str, resolution: str) -> Path:
    files = fetch_json(f"{API}/files/{asset_id}")
    try:
        gltf = files["gltf"][resolution]["gltf"]
    except KeyError as error:
        raise SystemExit(f"Pas de glTF {resolution} pour {asset_id}") from error
    folder = CACHE / "models" / asset_id
    main = folder / Path(gltf["url"]).name
    download(gltf["url"], main)
    for relative, entry in gltf.get("include", {}).items():
        download(entry["url"], folder / relative)
    return main


def fetch_texture(asset_id: str, resolution: str) -> Path:
    files = fetch_json(f"{API}/files/{asset_id}")
    folder = CACHE / "textures" / asset_id
    for key, name in TEXTURE_MAPS.items():
        entry = files.get(key, {}).get(resolution, {}).get("jpg") or files.get(key, {}).get(resolution, {}).get("png")
        if entry is None:
            continue
        suffix = Path(entry["url"]).suffix
        download(entry["url"], folder / f"{name}{suffix}")
    return folder


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("kind", choices=["model", "texture"])
    parser.add_argument("asset_id")
    parser.add_argument("--res", default="1k", choices=["1k", "2k", "4k"])
    args = parser.parse_args()
    result = fetch_model(args.asset_id, args.res) if args.kind == "model" else fetch_texture(args.asset_id, args.res)
    print(result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
