"""Prépare la main de MakeHuman (CC0) pour l'atelier : une main gauche anatomique,
ses poids d'os et un carré de peau, rangés dans `sources/`. À relancer seulement
pour changer de morphologie.

Cache attendu dans `art/_downloads/makehuman/` :
- `mpfb/data` : données de l'extension MPFB (extensions.blender.org) ;
- `hands01/targets`, `skins/` : paquets « hands01 » et « makehuman_system_assets »
  (static.makehumancommunity.org/assets/assetpacks.html)."""

from __future__ import annotations

import gzip
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
CACHE = HERE.parents[2] / "art" / "_downloads" / "makehuman"
SKIN = "young_caucasian_male/young_lightskinned_male_diffuse.png"
SHAPES = [("mpfb/data/targets/macrodetails/caucasian-male-young.target.gz", 1.0),
          ("mpfb/data/targets/macrodetails/universal-male-young-averagemuscle-averageweight.target.gz", 1.0),
          ("hands01/targets/hands/jujube_knobby_knuckles.target", 0.75), ("hands01/targets/hands/mindfront_hand_hypothenar.target", 0.7),
          ("hands01/targets/hands/mindfront_hand_fingers_correction.target", 0.7), ("hands01/targets/hands/mindfront_hand_thenar_eminence.target", 0.7)]
METERS = 0.1
WRIST = 1
# Os MakeHuman → articulation OpenXR dont il part.
BONES = {"wrist.L": 1, "lowerarm02.L": 1, "lowerarm01.L": 1}
BONES |= {"finger1-%d.L" % (k + 1): 2 + k for k in range(3)}
for finger in range(4):
    BONES["metacarpal%d.L" % (finger + 1)] = 6 + finger * 5
    BONES |= {"finger%d-%d.L" % (finger + 2, k + 1): 7 + finger * 5 + k for k in range(3)}
# Peau gardée au-dessus du poignet (m), et taille du carré de peau d'origine.
ARM = 0.062
SHEET = 2048
CORNER, SQUARE = (1164, 20), 402


def _read() -> tuple:
    verts, uvs, groups, group = [], [], {}, ""
    for line in open(CACHE / "mpfb/data/3dobjs/base.obj"):
        part = line.split()
        if not part:
            continue
        if part[0] == "v":
            verts.append([float(x) for x in part[1:4]])
        elif part[0] == "vt":
            uvs.append([float(x) for x in part[1:3]])
        elif part[0] == "g":
            group = part[1]
        elif part[0] == "f":
            groups.setdefault(group, []).append([tuple(int(x) - 1 for x in corner.split("/")[:2]) for corner in part[1:]])
    verts = np.array(verts)
    for path, amount in SHAPES:
        opened = gzip.open(CACHE / path, "rt") if path.endswith("gz") else open(CACHE / path)
        for line in opened:
            part = line.split()
            if len(part) == 4 and part[0][0] != "#":
                verts[int(part[0])] += amount * np.array([float(x) for x in part[1:]])
    return verts * METERS, np.array(uvs), groups


def _place(end: dict, verts: np.ndarray, groups: dict) -> np.ndarray:
    if end["strategy"] == "CUBE":
        cube = {i for face in groups[end["cube_name"]] for i, _uv in face}
        return verts[sorted(cube)].mean(axis=0)
    if end["strategy"] == "MEAN":
        return verts[end["vertex_indices"]].mean(axis=0)
    return verts[end["vertex_index"]]


def _turn(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """Rotation qui amène la direction `a` sur `b`."""
    axis, cos = np.cross(a, b), a @ b
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + k + k @ k / (1.0 + cos)


def main() -> None:
    verts, uvs, groups = _read()
    rig = json.load(open(CACHE / "mpfb/data/rigs/standard/rig.default.json"))
    rig = rig.get("bones", rig)
    at = np.zeros((26, 3))
    for bone, joint in BONES.items():
        if not bone.startswith("lowerarm"):
            at[joint] = _place(rig[bone]["head"], verts, groups)
    for tip, bone in ((5, "finger1-3.L"), (10, "finger2-3.L"), (15, "finger3-3.L"), (20, "finger4-3.L"), (25, "finger5-3.L")):
        at[tip] = _place(rig[bone]["tail"], verts, groups)
    elbow = _place(rig["lowerarm02.L"]["head"], verts, groups)
    at[0] = at[WRIST] * 0.42 + at[12] * 0.58
    # Repère de `VrHandPose.frame()` : doigts vers -z, dos de la main vers +y.
    ahead = at[12] - at[WRIST]
    ahead /= np.linalg.norm(ahead)
    back = -np.cross(ahead, at[7] - at[22])
    back /= np.linalg.norm(back)
    frame = np.stack([np.cross(ahead, back), back, -ahead])
    heart = at[0].copy()
    verts, at, elbow = [(p - heart) @ frame.T for p in (verts, at, elbow)]

    table = json.load(open(CACHE / "mpfb/data/rigs/standard/weights.default.json"))["weights"]
    weights = np.zeros((len(verts), 26))
    arm = np.zeros(len(verts))
    for bone, pairs in table.items():
        for index, share in pairs:
            if bone in BONES:
                weights[index, BONES[bone]] += share
            if bone.startswith("lowerarm") and bone.endswith(".L"):
                arm[index] += share
    # L'avant-bras prolonge la main bien droit : la montre et la manche s'y posent.
    way = elbow - at[WRIST]
    straight = _turn(way / np.linalg.norm(way), np.array((0.0, 0.0, 1.0)))
    bent = (verts - at[WRIST]) @ straight.T + at[WRIST]
    verts = verts + (bent - verts) * np.clip(arm, 0, 1)[:, None]

    limit = at[WRIST][2] + ARM
    faces = [f for f in groups["body"] if all(weights[i].sum() > 0.5 and verts[i][2] < limit for i, _uv in f)]
    used = sorted({i for f in faces for i, _uv in f})
    where = {i: k for k, i in enumerate(used)}
    picked = weights[used] / weights[used].sum(axis=1, keepdims=True)
    np.savez_compressed(HERE / "sources" / "hand.npz", verts=verts[used].astype(np.float32), joints=at.astype(np.float32), weights=picked.astype(np.float32),
                        faces=np.array([[where[i] for i, _uv in f] for f in faces], dtype=np.int32),
                        uvs=np.array([[uvs[t] for _i, t in f] for f in faces], dtype=np.float32))
    top = SHEET - CORNER[1] - SQUARE
    sheet = Image.open(CACHE / "skins" / SKIN).convert("RGB")
    sheet.crop((CORNER[0], top, CORNER[0] + SQUARE, top + SQUARE)).save(HERE / "sources" / "hand_skin.png")
    nails = Image.open(CACHE / "mpfb/data/textures/mpfb_fingernails.jpg").convert("L")
    print("ongles", nails.size)
    nails.resize((SHEET, SHEET)).crop((CORNER[0], top, CORNER[0] + SQUARE, top + SQUARE)).save(HERE / "sources" / "hand_nails.png")
    print(len(used), "sommets,", len(faces), "faces ; poignet", at[WRIST], "majeur", at[15])
    ring = verts[used][np.abs(verts[used][:, 2] - at[WRIST][2] - 0.026) < 0.005]
    print("poignet :", ring.min(axis=0), ring.max(axis=0))
    for k in range(26):
        print(k, np.round(at[k], 4))


if __name__ == "__main__":
    main()
