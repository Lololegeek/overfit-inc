"""Télécharge des assets Poly Haven (CC0) et les range, prêts à versionner, dans art/_out/.

Modèles : le glTF est empaqueté en un seul .glb (géométrie et textures dedans).
Textures : couleur, normale (OpenGL), rugosité et AO en JPEG.
HDRI : le ciel est ramené en image JPEG (exposition automatique, tonemapping doux),
bien plus légère qu'un .hdr pour le build web ; le soleil, lui, reste une lumière du jeu.
Usage :
    python tools/assets/fetch_polyhaven.py model:street_lamp_02:1k:street/lamp_post_b \
        texture:asphalt_04:2k
"""

from __future__ import annotations

import json
import struct
import sys
import urllib.request
from pathlib import Path

API = "https://api.polyhaven.com"
USER_AGENT = "overfit-inc-asset-pipeline"
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "_out"
TEXTURE_MAPS = {"Diffuse": "diffuse", "nor_gl": "normal", "Rough": "roughness", "AO": "ao"}
MIME = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png"}


def fetch(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=180) as response:
        return response.read()


def fetch_json(url: str) -> dict:
    return json.loads(fetch(url))


def pad4(data: bytes, fill: bytes = b"\x00") -> bytes:
    return data + fill * ((4 - len(data) % 4) % 4)


def pack_glb(gltf: dict, files: dict[str, bytes]) -> bytes:
    """Un seul buffer : les .bin d'origine puis chaque image, alignés sur 4 octets."""
    blob = bytearray()
    buffer_offsets: list[int] = []
    for buffer in gltf.get("buffers", []):
        buffer_offsets.append(len(blob))
        blob += pad4(files[buffer["uri"]])
    for view in gltf.get("bufferViews", []):
        view["byteOffset"] = view.get("byteOffset", 0) + buffer_offsets[view["buffer"]]
        view["buffer"] = 0
    for image in gltf.get("images", []):
        uri = image.pop("uri")
        data = files[uri]
        gltf.setdefault("bufferViews", []).append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        image["bufferView"] = len(gltf["bufferViews"]) - 1
        image["mimeType"] = MIME[Path(uri).suffix.lower()]
        blob += pad4(data)
    gltf["buffers"] = [{"byteLength": len(blob)}]
    json_chunk = pad4(json.dumps(gltf, separators=(",", ":")).encode("utf-8"), b" ")
    bin_chunk = bytes(blob)
    total = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
    return (struct.pack("<III", 0x46546C67, 2, total)
            + struct.pack("<II", len(json_chunk), 0x4E4F534A) + json_chunk
            + struct.pack("<II", len(bin_chunk), 0x004E4942) + bin_chunk)


def note(line: str) -> None:
    """Affiche et garde une ligne du manifeste (source, auteurs) pour CREDITS.md."""
    print(line)
    OUT.mkdir(parents=True, exist_ok=True)
    with (OUT / "manifest.tsv").open("a", encoding="utf-8") as manifest:
        manifest.write(line + "\n")


def fetch_model(asset_id: str, resolution: str, destination: str) -> None:
    files = fetch_json(f"{API}/files/{asset_id}")
    entry = files["gltf"][resolution]["gltf"]
    gltf = json.loads(fetch(entry["url"]))
    blobs = {relative: fetch(include["url"]) for relative, include in entry.get("include", {}).items()}
    target = OUT / "models" / f"{destination}.glb"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(pack_glb(gltf, blobs))
    info = fetch_json(f"{API}/info/{asset_id}")
    note(f"model\t{asset_id}\t{target.relative_to(OUT)}\t{target.stat().st_size // 1024} Ko"
         f"\t{info.get('name')}\t{', '.join(info.get('authors', {}))}\t{info.get('polycount')}")


def fetch_texture(asset_id: str, resolution: str) -> None:
    files = fetch_json(f"{API}/files/{asset_id}")
    folder = OUT / "textures" / asset_id
    folder.mkdir(parents=True, exist_ok=True)
    for key, name in TEXTURE_MAPS.items():
        formats = files.get(key, {}).get(resolution, {})
        entry = formats.get("jpg") or formats.get("png")
        if entry is not None:
            (folder / f"{name}{Path(entry['url']).suffix}").write_bytes(fetch(entry["url"]))
    info = fetch_json(f"{API}/info/{asset_id}")
    note(f"texture\t{asset_id}\t{resolution}\t\t{info.get('name')}\t{', '.join(info.get('authors', {}))}\t")


def fetch_hdri(asset_id: str, resolution: str, destination: str, key: float = 0.55) -> None:
    import cv2  # opencv-python-headless, installé par le workflow
    import numpy as np

    files = fetch_json(f"{API}/files/{asset_id}")
    entry = files["hdri"][resolution]["hdr"]
    source = OUT / "_tmp" / f"{asset_id}.hdr"
    source.parent.mkdir(parents=True, exist_ok=True)
    source.write_bytes(fetch(entry["url"]))
    image = cv2.imread(str(source), cv2.IMREAD_ANYDEPTH | cv2.IMREAD_COLOR).astype(np.float32)
    height = image.shape[0]
    sky = image[: height // 2]
    luminance = sky @ np.array([0.0722, 0.7152, 0.2126], dtype=np.float32)
    exposure = key / max(float(np.percentile(luminance, 50)), 1e-4)
    mapped = image * exposure
    mapped = mapped * (1.0 + mapped / 9.0) / (1.0 + mapped)
    srgb = np.clip(mapped, 0.0, 1.0) ** (1.0 / 2.2)
    target = OUT / "sky" / f"{destination}.jpg"
    target.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(target), (srgb * 255.0 + 0.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    source.unlink()
    info = fetch_json(f"{API}/info/{asset_id}")
    note(f"hdri\t{asset_id}\t{target.relative_to(OUT)}\t{target.stat().st_size // 1024} Ko"
         f"\t{info.get('name')}\t{', '.join(info.get('authors', {}))}\t")


def main(args: list[str]) -> int:
    for spec in args:
        parts = spec.split(":")
        if parts[0] == "model":
            fetch_model(parts[1], parts[2] if len(parts) > 2 else "1k", parts[3] if len(parts) > 3 else parts[1])
        elif parts[0] == "hdri":
            fetch_hdri(parts[1], parts[2] if len(parts) > 2 else "2k", parts[3] if len(parts) > 3 else parts[1],
                       float(parts[4]) if len(parts) > 4 else 0.55)
        elif parts[0] == "texture":
            fetch_texture(parts[1], parts[2] if len(parts) > 2 else "1k")
        else:
            raise SystemExit(f"Spécification inconnue : {spec}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
