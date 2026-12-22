"""Installe un .glb récupéré dans assets/models/ comme le fait l'éditeur :
le .glb et son .import (textures extraites), plus chaque image extraite à côté
(<modèle>_<image>.jpg) avec son .import en « Lossy » (WebP), pour que le build
web reste léger même quand la CI importe le modèle pour la première fois.

Usage : python tools/assets/install_model.py <source.glb> <dest relatif à assets/models, sans .glb>
"""

from __future__ import annotations

import hashlib
import json
import random
import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MODELS = ROOT / "assets" / "models"
TEMPLATE = MODELS / "street" / "hydrant.glb"
TEXTURE_TEMPLATE = MODELS / "street" / "hydrant_fire_hydrant_diff_1k.jpg"
UID_CHARS = "abcdefghijklmnopqrstuvwxy012345678"
EXTENSIONS = {"image/jpeg": ".jpg", "image/png": ".png"}


def new_uid() -> str:
    return "uid://" + "".join(random.choice(UID_CHARS) for _ in range(13))


def res(path: Path) -> str:
    return "res://" + path.relative_to(ROOT).as_posix()


def write_import(template: Path, target: Path) -> None:
    old_res, new_res = res(template), res(target)
    old_hash = hashlib.md5(old_res.encode()).hexdigest()
    new_hash = hashlib.md5(new_res.encode()).hexdigest()
    lines = []
    skip = False
    for line in (template.parent / (template.name + ".import")).read_text(encoding="utf-8").splitlines():
        if line.startswith("generator_parameters="):
            skip = True
            continue
        if skip:
            if line.startswith("}"):
                skip = False
            continue
        if line.startswith("uid="):
            line = f'uid="{new_uid()}"'
        line = line.replace(old_res, new_res).replace(old_hash, new_hash)
        line = line.replace(template.name, target.name)
        lines.append(line)
    (target.parent / (target.name + ".import")).write_text("\n".join(lines) + "\n", encoding="utf-8")


def install(source: Path, destination: str) -> None:
    target = MODELS / f"{destination}.glb"
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)
    write_import(TEMPLATE, target)
    data = target.read_bytes()
    json_length = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + json_length])
    binary = data[20 + json_length + 8:]
    for image in gltf.get("images", []):
        view = gltf["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        payload = binary[start:start + view["byteLength"]]
        extracted = target.parent / f"{target.stem}_{image['name']}{EXTENSIONS[image['mimeType']]}"
        extracted.write_bytes(payload)
        write_import(TEXTURE_TEMPLATE, extracted)
    print(f"{destination} : {len(gltf.get('images', []))} textures, {target.stat().st_size // 1024} Ko")


if __name__ == "__main__":
    install(Path(sys.argv[1]), sys.argv[2])
