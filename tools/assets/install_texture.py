"""Installe une texture de surface récupérée (art/_out/textures/<id>/) dans
assets/textures/surfaces/<id>/, avec ses fichiers .import (compression VRAM,
mipmaps, carte normale marquée comme telle), sur le modèle de asphalt_02.

Usage : python tools/assets/install_texture.py <dossier source> <id> [<id>...]
"""

from __future__ import annotations

import hashlib
import random
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SURFACES = ROOT / "assets" / "textures" / "surfaces"
TEMPLATE = SURFACES / "asphalt_02"
MAPS = ("diffuse", "normal", "roughness")
UID_CHARS = "abcdefghijklmnopqrstuvwxy012345678"


def new_uid() -> str:
    return "uid://" + "".join(random.choice(UID_CHARS) for _ in range(13))


def install(source: Path, texture_id: str) -> None:
    target = SURFACES / texture_id
    target.mkdir(parents=True, exist_ok=True)
    for name in MAPS:
        shutil.copyfile(source / texture_id / f"{name}.jpg", target / f"{name}.jpg")
        template = (TEMPLATE / f"{name}.jpg.import").read_text(encoding="utf-8")
        old_res = f"res://assets/textures/surfaces/asphalt_02/{name}.jpg"
        new_res = f"res://assets/textures/surfaces/{texture_id}/{name}.jpg"
        old_hash = hashlib.md5(old_res.encode()).hexdigest()
        new_hash = hashlib.md5(new_res.encode()).hexdigest()
        lines = []
        for line in template.splitlines():
            if line.startswith("uid="):
                line = f'uid="{new_uid()}"'
            lines.append(line.replace(old_res, new_res).replace(old_hash, new_hash))
        (target / f"{name}.jpg.import").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{texture_id} installée")


def main(args: list[str]) -> int:
    source = Path(args[0])
    for texture_id in args[1:]:
        install(source, texture_id)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
