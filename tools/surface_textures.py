"""Copie des textures Poly Haven (CC0) du cache vers assets/textures/surfaces/.

Usage :
    python tools/polyhaven_fetch.py texture red_brick_03      (d'abord, si besoin)
    python tools/surface_textures.py red_brick_03 asphalt_02 ...

Garde la couleur, la normale (OpenGL) et la rugosité, réencodées en JPEG pour
alléger le dépôt. Les surfaces sont décrites dans src/world3d/kit/surface_library.gd.
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "art" / "_downloads" / "textures"
OUT = ROOT / "assets" / "textures" / "surfaces"
MAPS = ("diffuse", "normal", "roughness")
QUALITY = 84


def install(texture_id: str) -> None:
    source = CACHE / texture_id
    if not source.is_dir():
        raise SystemExit(f"texture absente du cache : {texture_id} (lancer polyhaven_fetch.py)")
    target = OUT / texture_id
    target.mkdir(parents=True, exist_ok=True)
    for name in MAPS:
        image = Image.open(source / f"{name}.jpg")
        image = image.convert("L") if name == "roughness" else image.convert("RGB")
        image.save(target / f"{name}.jpg", "JPEG", quality=QUALITY, optimize=True)
    print(f"{texture_id} -> {target.relative_to(ROOT)}")


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    for texture_id in sys.argv[1:]:
        install(texture_id)


if __name__ == "__main__":
    main()
