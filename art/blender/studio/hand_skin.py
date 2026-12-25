"""Cuit la peau des mains : couleur, relief et brillance en 2048, dans les UV de
`hand_mesh.py`. La teinte part de la photo de peau MakeHuman (CC0) ; tout le détail
fin (cellules, plis des articulations, empreintes, tendons, veines, ongles) est
calculé en trois dimensions, sans raccord visible.

    python art/blender/studio/hand_skin.py"""

from __future__ import annotations

import sys
from pathlib import Path

import bpy
import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
from hand_mesh import SOURCES, SQUARE, SHEET, Hand  # noqa: E402

OUT = Path(__file__).parents[3] / "assets" / "textures" / "props"
SIZE = 2048
FINGERS = [(7, 8, 9, 10), (12, 13, 14, 15), (17, 18, 19, 20), (22, 23, 24, 25)]
THUMB = (3, 4, 5)


def smooth(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def bump(x: np.ndarray, width: float) -> np.ndarray:
    return np.exp(-(x / width) ** 2)


# --- Du maillage aux pixels ------------------------------------------------------------

def raster(hand: Hand) -> dict[str, np.ndarray]:
    """Position et normale de la peau sous chaque pixel couvert."""
    spot = np.full((SIZE, SIZE, 3), np.nan, dtype=np.float32)
    normal = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    for face, uv in zip(hand.faces, hand.uvs):
        for corners in ((0, 1, 2), (0, 2, 3)):
            ids = face[list(corners)]
            tri = np.stack([uv[list(corners)][:, 0] * SIZE, (1.0 - uv[list(corners)][:, 1]) * SIZE], axis=1)
            low = np.maximum(np.floor(tri.min(axis=0) - 1.0).astype(int), 0)
            high = np.minimum(np.ceil(tri.max(axis=0) + 1.0).astype(int), SIZE - 1)
            a, b, c = tri
            area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(area) < 1e-9:
                continue
            gx, gy = np.meshgrid(np.arange(low[0], high[0] + 1) + 0.5, np.arange(low[1], high[1] + 1) + 0.5)
            wb = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / area
            wc = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / area
            wa = 1.0 - wb - wc
            inside = np.minimum(np.minimum(wa, wb), wc) > -0.02
            if not inside.any():
                continue
            part = np.stack([wa, wb, wc], axis=-1)[inside]
            rows, cols = np.nonzero(inside)
            spot[rows + low[1], cols + low[0]] = part @ hand.verts[ids]
            normal[rows + low[1], cols + low[0]] = part @ hand.normals[ids]
    mask = ~np.isnan(spot[..., 0])
    normal[mask] /= np.linalg.norm(normal[mask], axis=1)[:, None]
    return {"mask": mask, "spot": spot, "normal": normal}


# --- Bruits en trois dimensions --------------------------------------------------------

def _hash(cell: np.ndarray, salt: int) -> np.ndarray:
    n = (cell[..., 0] * 73856093 ^ cell[..., 1] * 19349663 ^ cell[..., 2] * 83492791 ^ salt * 2654435761) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / float(0xFFFFFF)


def cells(p: np.ndarray, size: float) -> np.ndarray:
    """Écart entre les deux grains les plus proches : 0 sur les sillons."""
    q = p / size
    base = np.floor(q).astype(np.int64)
    first = np.full(len(p), 9.0, dtype=np.float32)
    second = first.copy()
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                cell = base + (i, j, k)
                grain = cell + np.stack([_hash(cell, s) for s in (1, 2, 3)], axis=-1)
                d = np.linalg.norm(q - grain, axis=1).astype(np.float32)
                second = np.minimum(second, np.maximum(first, d))
                first = np.minimum(first, d)
    return second - first


def noise(p: np.ndarray, size: float, salt: int = 7) -> np.ndarray:
    """Bruit doux entre -1 et 1."""
    q = p / size
    base = np.floor(q).astype(np.int64)
    t = q - base
    t = t * t * (3 - 2 * t)
    total = np.zeros(len(p))
    for i in (0, 1):
        for j in (0, 1):
            for k in (0, 1):
                weight = np.abs(1 - i - t[:, 0]) * np.abs(1 - j - t[:, 1]) * np.abs(1 - k - t[:, 2])
                total += weight * _hash(base + (i, j, k), salt)
    return total * 2 - 1


# --- La peau -----------------------------------------------------------------------------

def line(p: np.ndarray, path: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Distance au chemin (vu de dessus) et avancée le long de celui-ci (0 à 1)."""
    best = np.full(len(p), 9.0)
    along = np.zeros(len(p))
    for k in range(len(path) - 1):
        a, b = path[k][[0, 2]], path[k + 1][[0, 2]]
        t = np.clip(((p[:, [0, 2]] - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(p[:, [0, 2]] - a - t[:, None] * (b - a), axis=1)
        closer = d < best
        best = np.where(closer, d, best)
        along = np.where(closer, (k + t) / (len(path) - 1), along)
    return best, along


def skin(p: np.ndarray, n: np.ndarray, at: np.ndarray, sheet: np.ndarray, nail: np.ndarray) -> dict[str, np.ndarray]:
    back = smooth(-0.15, 0.55, n[:, 1])
    height = np.zeros(len(p))
    crease = np.zeros(len(p))
    red = np.zeros(len(p))
    print_area = np.zeros(len(p))
    knuckle = np.zeros(len(p))
    wobble = noise(p, 0.006) * 0.0007 + noise(p, 0.0021, 9) * 0.00012
    chains = [(k, chain) for k, chain in enumerate(FINGERS)] + [(4, THUMB)]
    for index, chain in chains:
        wide = 0.0135 if index < 4 else 0.017
        for k in range(1, len(chain) - (1 if index < 4 else 1)):
            spot, before, after = at[chain[k]], at[chain[k - 1]], at[chain[k + 1]]
            way = (after - before) / np.linalg.norm(after - before)
            near = smooth(wide * 1.25, wide * 0.8, np.linalg.norm(p - spot, axis=1))
            along = (p - spot) @ way + wobble
            top = smooth(-0.1, 0.6, (n @ np.cross(np.cross(way, (0, 1.0, 0)), way)))
            first = (k == 1 and index < 4)
            # Dos : un éventail de rides serrées sur la bosse de l'articulation.
            reach = 0.0052 if first else 0.0034
            step = 0.00155 if first else 0.0013
            # Elles se resserrent, s'interrompent et se rejoignent au hasard.
            uneven = along + noise(p, 0.0034, 60 + index) * 0.0007 + noise(p, 0.0085, 70 + index) * 0.0009
            folds = np.abs(np.sin(uneven / step * np.pi)) ** 0.55
            amount = near * top * bump(along - 0.0004, reach) * smooth(-0.55, 0.45, noise(p, 0.0036, 80 + index + k * 5))
            height -= (1 - folds) * amount * 0.00036
            crease += (1 - folds) * amount * 0.5
            knuckle = np.maximum(knuckle, near * top * bump(along, reach * 1.5))
            red += near * top * bump(along, reach * 1.6) * 0.5
            # Dessous : un ou deux vrais plis de flexion.
            under = near * (1 - top)
            for shift in ((-0.0011, 0.0014) if first else (0.0,)):
                fold = bump(along + shift + wobble * 0.8, 0.00055)
                height -= fold * under * 0.00034
                crease += fold * under * 0.6
        # Racine du doigt, côté paume.
        if index < 4:
            base, after = at[chain[0]], at[chain[1]]
            way = (after - base) / np.linalg.norm(after - base)
            along = (p - base) @ way - 0.0225 + wobble
            side = np.linalg.norm(p - base - np.outer((p - base) @ way, way), axis=1)
            under = smooth(0.021, 0.013, side) * (1 - back)
            for shift in (0.0, 0.0022):
                fold = bump(along + shift, 0.0006)
                height -= fold * under * 0.00030
                crease += fold * under * 0.45
        # Pulpe : empreinte en boucles, et bout du doigt plus rosé.
        tip, last = at[chain[-1]], at[chain[-2]]
        way = (tip - last) / np.linalg.norm(tip - last)
        share = (p - last) @ way / np.linalg.norm(tip - last)
        close = smooth(0.021, 0.013, np.linalg.norm(p - (last + tip) * 0.5, axis=1)) * smooth(0.12, 0.35, share)
        pulp = close * (1 - smooth(-0.35, 0.15, (n @ np.cross(np.cross(way, (0, 1.0, 0)), way))))
        heart = last + (tip - last) * 0.62
        rings = np.linalg.norm((p - heart) * (1.0, 1.0, 1.0), axis=1) + noise(p, 0.005, 21) * 0.0009
        height += np.sin(rings / 0.00058 * 2 * np.pi) * pulp * 0.00003
        print_area = np.maximum(print_area, pulp)
        red += close * 0.35
    # Dos de la main : tendons tirés vers chaque articulation, veines qui bifurquent.
    wrist = at[1]
    fade = back * smooth(0.075, 0.045, p[:, 2]) * smooth(-0.052, -0.030, p[:, 2])
    for index, chain in enumerate(FINGERS):
        start = wrist + ((1.5 - index) * 0.006, 0, -0.012)
        d, along = line(p, np.array([start, at[chain[0]] + (0, 0, 0.004)]))
        height += bump(d, 0.0026) * fade * (0.25 + 0.75 * along) * 0.00055
    veins = [[(0.012, 0, 0.115), (0.010, 0, 0.082), (0.014, 0, 0.052), (0.008, 0, 0.022), (0.016, 0, -0.006), (0.018, 0, -0.034)],
             [(0.008, 0, 0.022), (-0.006, 0, 0.004), (-0.011, 0, -0.018), (-0.009, 0, -0.038)],
             [(-0.014, 0, 0.110), (-0.016, 0, 0.070), (-0.020, 0, 0.040), (-0.024, 0, 0.012), (-0.030, 0, -0.012), (-0.032, 0, -0.030)],
             [(-0.024, 0, 0.012), (-0.011, 0, -0.018)]]
    vein = np.zeros(len(p))
    curl = p + np.stack([noise(p, 0.012, 31) * 0.0022, np.zeros(len(p)), noise(p, 0.012, 32) * 0.0022], axis=1)
    for path in veins:
        d, _along = line(curl, np.array(path))
        vein = np.maximum(vein, bump(d, 0.0019) * (0.7 + 0.3 * noise(p, 0.02, 33)))
    vein *= smooth(0.1, 0.7, n[:, 1]) * smooth(-0.044, -0.030, p[:, 2])
    height += vein * 0.00034
    # Grain de la peau : losanges sur le dos, plus fins et plus plats côté paume.
    stretch = p * (1.0, 1.0, 0.8)
    coarse, fine = cells(stretch, 0.00125), cells(stretch, 0.00068)
    grain = (1 - smooth(0.0, 0.22, coarse)) * 0.6 + (1 - smooth(0.0, 0.25, fine)) * 0.4
    bare = 1 - nail
    height -= grain * (0.35 + 0.65 * back) * (1 - 0.8 * print_area) * bare * 0.000042
    height += noise(p, 0.0022, 13) * 0.00003 * bare
    # Les lignes de la paume viennent de la photo.
    luma = sheet @ (0.3, 0.59, 0.11)
    return {"height": height, "crease": np.clip(crease, 0, 1), "red": np.clip(red, 0, 1), "vein": vein, "grain": grain, "back": back,
            "print": print_area, "knuckle": knuckle, "luma": luma}


def spread(image: np.ndarray, mask: np.ndarray, steps: int = 24) -> np.ndarray:
    """Déborde les couleurs autour des îlots, contre les liserés."""
    image, done = image.copy(), mask.copy()
    for _ in range(steps):
        total, count = np.zeros_like(image), np.zeros(done.shape)
        for axis, way in ((0, 1), (0, -1), (1, 1), (1, -1)):
            moved = np.roll(done, way, axis)
            total += np.roll(image, way, axis) * moved[..., None]
            count += moved
        fresh = ~done & (count > 0)
        image[fresh] = total[fresh] / count[fresh][:, None]
        done |= fresh
    return image


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hand = Hand()
    area = raster(hand)
    mask = area["mask"]
    p, n = area["spot"][mask].astype(float), area["normal"][mask].astype(float)
    source = Image.open(SOURCES / "hand_skin.png")
    arm = np.zeros((SIZE, SIZE), dtype=bool)
    arm[:int(SIZE * 52 / SQUARE), :int(SIZE * 140 / SQUARE)] = True
    sheet = np.asarray(source.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2)), dtype=float) / 255.0
    broad = np.asarray(source.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(16)), dtype=float) / 255.0
    nails = np.asarray(Image.open(SOURCES / "hand_nails.png").resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(9)), dtype=float) / 255.0
    nail = smooth(0.40, 0.50, nails)[mask]
    detail = skin(p, n, hand.joints, sheet[mask], nail)

    # Couleur. L'avant-bras n'est pas dans le carré : il reprend la teinte du poignet.
    color = sheet[mask]
    wrist = color[(np.abs(p[:, 2] - 0.050) < 0.006) & ~arm[mask]]
    tone = np.median(wrist, axis=0)
    lost = arm[mask] | (p[:, 2] > 0.062)
    mix = np.maximum(lost, smooth(0.048, 0.062, p[:, 2]))[:, None]
    mottle = (noise(p, 0.009, 41) * 0.018 + noise(p, 0.0028, 42) * 0.014)[:, None]
    color = color * (1 - mix) + tone * mix
    # Les contrastes de la photo remontent un peu, sans les taches trop larges.
    even = np.median(color, axis=0)
    color = color + (color - broad[mask]) * 0.7 * (1 - mix) + (even - color) * 0.18
    color = color * (1 + mottle * (1.0, 1.25, 1.35))
    color *= 1 - detail["red"][:, None] * np.array((0.0, 0.10, 0.10))
    color *= 1 - detail["crease"][:, None] * np.array((0.16, 0.27, 0.29))
    color *= 1 - detail["grain"][:, None] * np.array((0.025, 0.045, 0.05)) * (1 - nail)[:, None]
    color *= 1 - detail["vein"][:, None] * np.array((0.035, 0.012, -0.004))
    # Ongles : rose, lunule claire à la base, bord libre presque blanc.
    height = detail["height"]
    for chain in FINGERS + [THUMB]:
        tip, last = hand.joints[chain[-1]], hand.joints[chain[-2]]
        near = np.linalg.norm(p - tip, axis=1) < 0.016
        here = near & (nail > 0.02)
        if not here.any():
            continue
        way = (tip - last) / np.linalg.norm(tip - last)
        along = p[here] @ way
        solid = nail[here] > 0.6
        low, high = np.percentile(along[solid], (1, 99))
        share = (along - low) / (high - low)
        pink = np.array((0.86, 0.63, 0.57)) + smooth(0.30, 0.12, share)[:, None] * np.array((0.05, 0.10, 0.11)) \
            + smooth(0.86, 0.93, share)[:, None] * np.array((0.06, 0.20, 0.20))
        color[here] = color[here] * (1 - nail[here][:, None]) + pink * nail[here][:, None]
        rim = 4 * nail[here] * (1 - nail[here])
        color[here] *= 1 - rim[:, None] * np.array((0.18, 0.30, 0.30))
        height[here] += nail[here] * 0.00022 - rim * 0.00016
        print("ongle", chain, "%.1f mm" % ((high - low) * 1000))
    picture = np.full((SIZE, SIZE, 3), 1.0) * tone
    picture[mask] = np.clip(color, 0, 1)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((spread(picture, mask) * 255).astype(np.uint8)).save(OUT / "skin_color.jpg", quality=93)

    # Relief : pente de la hauteur rapportée à la taille réelle d'un pixel.
    field = np.zeros((SIZE, SIZE, 1))
    field[mask] = height[:, None]
    field = spread(field, mask, 3)[..., 0]
    lines = np.zeros((SIZE, SIZE, 1))
    lines[mask] = ((sheet - broad)[mask] @ (0.3, 0.59, 0.11) * (1 - detail["back"]) * (1 - nail) * (1 - mix[:, 0]))[:, None]
    field += spread(lines, mask, 3)[..., 0] * 0.0035
    spot = spread(np.nan_to_num(area["spot"]).astype(float), mask, 3)
    across = np.linalg.norm(np.gradient(spot, axis=1), axis=2)
    down = np.linalg.norm(np.gradient(spot, axis=0), axis=2)
    usual = np.median(across[mask])
    slope_x = np.gradient(field, axis=1) / np.clip(across, usual * 0.4, usual * 3)
    slope_y = np.gradient(field, axis=0) / np.clip(down, usual * 0.4, usual * 3)
    limit = 1.1
    normal = np.stack([-np.clip(slope_x, -limit, limit), np.clip(slope_y, -limit, limit), np.ones_like(field)], axis=-1)
    normal /= np.linalg.norm(normal, axis=2)[..., None]
    normal[~mask] = (0, 0, 1)
    Image.fromarray(((spread(normal, mask, 12) * 0.5 + 0.5) * 255).round().astype(np.uint8)).save(OUT / "skin_normal.jpg", quality=95, subsampling=0)

    # Rugosité dans les gris : ongle vernissé, paume mate, plis secs.
    rough = 0.56 + 0.06 * (1 - detail["back"]) + 0.12 * detail["crease"] + 0.07 * detail["grain"] + noise(p, 0.006, 51) * 0.04 - 0.04 * detail["knuckle"]
    rough = rough * (1 - nail) + 0.27 * nail
    gray = np.full((SIZE, SIZE, 1), 0.6)
    gray[mask] = np.clip(rough, 0, 1)[:, None]
    shine = Image.fromarray((spread(gray, mask)[..., 0] * 255).astype(np.uint8)).resize((SIZE // 2, SIZE // 2), Image.LANCZOS)
    shine.save(OUT / "skin_rough.jpg", quality=88)
    print("pixel : %.2f mm, couverture %d %%" % (usual * 1000, mask.mean() * 100))


if __name__ == "__main__":
    main()
