"""Le conducteur vu par ses propres yeux : manches, jambes, et l'aiguille des
compteurs. Repère de la voiture : avant vers +z, conducteur à gauche (+x)."""

from __future__ import annotations

import math

from kit import shade
from registry import model


@model("vr")
def dial_needle(m) -> None:
    """Aiguille de compteur : pointe vers +y, face au conducteur vers +z."""
    outline = [(-0.0018, -0.011), (0.0018, -0.011), (0.0015, 0.02), (0.0005, 0.046), (-0.0005, 0.046), (-0.0015, 0.02)]
    m.extrude(outline, 0.0012, (0, 0, 0.0008), mat="OF_glow", color="#ff5a3c")
    m.cyl(0.0075, 0.005, (0, 0, 0.002), "OF_matte", "#1a1b20", axis="z", seg=20)


HOODIE = "#5a4c94"
JEANS = "#4a5f85"


def _ring(center, across, up, wide: float, tall: float, count: int = 16, crease: float = 0.0, phase: float = 0.0) -> list:
    """Contour ovale autour de `center`, un peu froissé."""
    points = []
    for k in range(count):
        a = 2 * math.pi * k / count
        swell = 1.0 + crease * math.sin(3 * a + phase)
        points.append(tuple(center[i] + across[i] * math.cos(a) * wide * swell + up[i] * math.sin(a) * tall * swell for i in range(3)))
    return points


def _limb(m, path, mat: str, color: str, crease: float = 0.03, steps: int = 5) -> None:
    """Manche ou jambe : (x, y, z, rayon) le long d'une courbe, avec des plis."""
    from mathutils import Vector

    from kit import smooth_path
    line = smooth_path([p[:3] for p in path], steps)
    rows = []
    for k, at in enumerate(line):
        ahead = (line[min(k + 1, len(line) - 1)] - line[max(k - 1, 0)]).normalized()
        across = ahead.cross(Vector((0, 1, 0))).normalized()
        up = across.cross(ahead).normalized()
        share = k / (len(line) - 1) * (len(path) - 1)
        low = min(int(share), len(path) - 2)
        r = path[low][3] + (path[low + 1][3] - path[low][3]) * (share - low)
        r *= 1.0 + 0.035 * math.sin(k * 2.1)
        rows.append(_ring(at, across, up, r, r, crease=crease, phase=k * 0.9))
    m.loft(rows, mat=mat, color=color, sharp=80)


@model("vr")
def driver_forearm(m) -> None:
    """Manche de sweat : poignet à l'origine, coude vers +z."""
    _limb(m, [(0, 0, 0.055, 0.0375), (0, 0, 0.09, 0.041), (0, 0.002, 0.15, 0.045), (0, 0.003, 0.23, 0.05), (0, 0, 0.33, 0.055)], "OF_fabric", HOODIE)
    m.lathe([(0.0345, 0.031), (0.0375, 0.033), (0.0378, 0.066), (0.036, 0.069)], mat="OF_fabric", color=shade(HOODIE, 0.72), seg=80, rot=(90, 0, 0),
            wave=lambda a, y: 1.0 + 0.012 * math.cos(a * 40))


@model("vr")
def driver_lap(m) -> None:
    """Jambes et ventre du conducteur, dans le repère de la voiture."""
    for side in (-1, 1):
        foot = 0.42 if side > 0 else 0.29
        knee = 0.36 + side * 0.17
        _limb(m, [(0.36 + side * 0.09, 0.545, -0.32, 0.086), (0.36 + side * 0.135, 0.548, -0.1, 0.078), (knee, 0.553, 0.1, 0.066),
                  (knee - side * 0.01, 0.5, 0.21, 0.06), ((knee + foot) / 2, 0.4, 0.31, 0.052), (foot, 0.31, 0.4, 0.05)], "OF_fabric", JEANS)
        # Baskets : semelle, dessus, bout.
        with m.push(at=(foot, 0.27, 0.45), rot=(-28 if side < 0 else -14, 0, 0)):
            m.box((0.085, 0.024, 0.25), (0, -0.03, 0.02), "OF_rubber", "#f0f0ee", r=0.011)
            m.ball((0.041, 0.043, 0.105), (0, 0.0, 0.03), "OF_fabric", "#5a3fd0")
            m.ball((0.039, 0.028, 0.045), (0, -0.01, 0.1), "OF_rubber", "#f0f0ee")
            for k in range(4):
                m.box((0.045, 0.005, 0.007), (0, 0.043 - k * 0.006, 0.0 + k * 0.022), "OF_fabric", "#ffffff", r=0.002, rot=(18, 0, 0))
    m.ball((0.175, 0.2, 0.125), (0.36, 0.7, -0.4), "OF_fabric", HOODIE)
    m.box((0.2, 0.045, 0.02), (0.36, 0.63, -0.278), "OF_fabric", shade(HOODIE, 0.8), r=0.009, rot=(-20, 0, 0))
    for side in (-1, 1):
        m.tube([(0.36 + side * 0.035, 0.86, -0.32), (0.36 + side * 0.04, 0.79, -0.288), (0.36 + side * 0.038, 0.72, -0.272)], 0.0035, "OF_fabric", "#e8e4ff", seg=8, smooth=4)
    # Ceinture bouclée : une vraie sangle plate, de l'épaule à la boucle.
    path = [(0.5, 0.95, -0.4), (0.45, 0.87, -0.325), (0.38, 0.76, -0.274), (0.3, 0.655, -0.268), (0.22, 0.575, -0.3)]
    m.sheet([[(x - 0.016, y - 0.014, z + 0.001), (x, y, z + 0.0035), (x + 0.016, y + 0.014, z + 0.001)] for x, y, z in path], "OF_fabric", "#1b1c21",
            facing=(0, 0.3, 1), thick=0.002)
    m.pad((0.045, 0.07, 0.022), (0.205, 0.555, -0.3), "OF_vinyl", "#17181c", n=4, square=6, rot=(-20, 0, 40))
    m.pad((0.026, 0.016, 0.01), (0.212, 0.565, -0.287), "OF_gloss", "#c22020", n=3, square=6, rot=(-20, 0, 40))
