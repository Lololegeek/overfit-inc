"""Briques des robots : coques galbées, articulations, vérins, mains."""

from __future__ import annotations

import math

STEEL = "#b9bec4"
DARK = "#1b1d21"
GRAPHITE = "#2b2e34"
ALU = "#8f959c"
GOLD = "#c9a24a"
EYES = "#6df2ff"
PAINT = "Paint_gloss"
WHITE = "#ffffff"
TRIM = "#d4d4d4"


def ring(w: float, h: float, square: float = 3.0, count: int = 28) -> list:
    """Contour arrondi (superellipse) de `w` × `h`."""
    points = []
    for k in range(count):
        a = 2 * math.pi * k / count
        c, s = math.cos(a), math.sin(a)
        points.append((math.copysign(abs(c) ** (2 / square), c) * w / 2, math.copysign(abs(s) ** (2 / square), s) * h / 2))
    return points


def hull(m, sections, mat: str = PAINT, color: str = WHITE, axis: str = "y", square: float = 3.0, count: int = 28,
         at=(0, 0, 0), rot=(0, 0, 0), sharp: float = 50.0) -> None:
    """Coque : sections (position, largeur, profondeur, décalage u, décalage v) le long de `axis`."""
    rows = []
    for section in sections:
        t, w, h = section[:3]
        du = section[3] if len(section) > 3 else 0.0
        dv = section[4] if len(section) > 4 else 0.0
        row = []
        for u, v in ring(w, h, square, count):
            u, v = u + du, v + dv
            row.append({"y": (u, t, v), "z": (u, v, t), "x": (t, u, v)}[axis])
        rows.append(row)
    m.loft(rows, at, mat, color, rot, sharp=sharp)


def smooth_hull(m, sections, steps: int = 4, **options) -> None:
    """Comme `hull`, avec des sections intermédiaires adoucies (Catmull-Rom)."""
    rows = [tuple(list(s) + [0.0] * (5 - len(s))) for s in sections]
    result = []
    for i in range(len(rows) - 1):
        p0, p1, p2, p3 = rows[max(i - 1, 0)], rows[i], rows[i + 1], rows[min(i + 2, len(rows) - 1)]
        for k in range(steps):
            t = k / steps
            result.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                                for a, b, c, d in zip(p0, p1, p2, p3)))
    result.append(rows[-1])
    fixed = [(r[0], max(r[1], 0.002), max(r[2], 0.002), r[3], r[4]) for r in result]
    hull(m, fixed, **options)


def joint(m, r: float, width: float, at=(0, 0, 0), axis: str = "x", accent: str = ALU) -> None:
    """Articulation : moteur sans balais, flasques vissés, joint sombre."""
    m.cyl(r, width, at, "OF_satin", GRAPHITE, axis=axis, seg=28, bevel=r * 0.12)
    m.cyl(r * 1.02, width * 0.16, at, "OF_metal", accent, axis=axis, seg=28, bevel=0.001)
    out = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis]
    for s in (-1, 1):
        p = tuple(a + o * s * width * 0.5 for a, o in zip(at, out))
        m.cyl(r * 0.72, width * 0.06, p, "OF_metal", accent, axis=axis, seg=24, bevel=0.0012)
        m.cyl(r * 0.24, width * 0.12, p, "OF_satin", DARK, axis=axis, seg=14, bevel=0.0008)
        for k in range(6):
            a = math.pi / 3 * k + 0.3
            u, v = math.cos(a) * r * 0.52, math.sin(a) * r * 0.52
            q = {"x": (0, u, v), "y": (u, 0, v), "z": (u, v, 0)}[axis]
            m.cyl(r * 0.07, width * 0.09, tuple(i + j for i, j in zip(p, q)), "OF_metal", STEEL, axis=axis, seg=8, bevel=0.0003)


def piston(m, a, b, r: float = 0.008) -> None:
    """Vérin entre deux points : corps noir, tige chromée, rotules."""
    mid = tuple(p * 0.5 + q * 0.5 for p, q in zip(a, b))
    m.tube([a, mid], r, "OF_satin", DARK, seg=12)
    m.tube([mid, b], r * 0.5, "OF_chrome", STEEL, seg=10)
    m.ball(r * 1.15, a, "OF_metal", ALU, seg=10)
    m.ball(r * 0.95, b, "OF_metal", ALU, seg=10)


def wires(m, points, tones=("#c9402f", "#1a1b1e", "#e0a52a"), r: float = 0.0028, gap: float = 0.006) -> None:
    for k, tone in enumerate(tones):
        m.tube([(x + gap * (k - 1), y, z) for x, y, z in points], r, "OF_rubber", tone, seg=6, smooth=4)


def bolts(m, places, r: float = 0.004, axis: str = "y") -> None:
    m.screws(places, r, axis)


def hand(m, side: float, size: float = 1.0) -> None:
    """Main à cinq doigts, paume vers la cuisse, doigts vers −y. Origine : poignet."""
    s = size
    m.cyl(0.026 * s, 0.03 * s, (0, -0.012 * s, 0), "OF_metal", ALU, seg=20)
    m.box((0.034 * s, 0.085 * s, 0.082 * s), (0, -0.066 * s, 0), "OF_satin", GRAPHITE, r=0.011 * s, seg=3)
    m.box((0.01 * s, 0.05 * s, 0.056 * s), (side * 0.016 * s, -0.062 * s, 0), PAINT, WHITE, r=0.004 * s)
    for k in range(4):
        z = (0.029 - 0.0193 * k) * s
        length = (0.031, 0.035, 0.033, 0.026)[k] * s
        y, x = -0.108 * s, 0.0
        for j, bend in enumerate((8, 22, 34)):
            a = math.radians(bend) * -side
            nx, ny = x + math.sin(a) * length * (1 - 0.16 * j), y - math.cos(a) * length * (1 - 0.16 * j)
            m.tube([(x, y, z), (nx, ny, z)], (0.0082 - 0.0009 * j) * s, "OF_satin", DARK if j % 2 else GRAPHITE, seg=10)
            m.ball(0.0088 * s, (x, y, z), "OF_metal", ALU, seg=10)
            x, y = nx, ny
        m.ball(0.0074 * s, (x, y, z), "OF_rubber", "#101113", seg=10)
    m.tube([(0, -0.045 * s, 0.036 * s), (-side * 0.008 * s, -0.075 * s, 0.06 * s), (-side * 0.018 * s, -0.108 * s, 0.062 * s)], 0.0095 * s, "OF_satin", GRAPHITE, seg=10, smooth=3)
    m.ball(0.0105 * s, (-side * 0.008 * s, -0.075 * s, 0.06 * s), "OF_metal", ALU, seg=10)
    m.ball(0.0088 * s, (-side * 0.018 * s, -0.108 * s, 0.062 * s), "OF_rubber", "#101113", seg=10)
