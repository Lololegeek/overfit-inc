"""Petits objets communs aux boutiques de la rue : cartes graphiques légères,
étiquettes de prix, colis, étoiles, caissons lumineux, vêtements, spots."""

from __future__ import annotations

import math

from kit import shade

BLACK = "#17181a"
DARK = "#26282c"
STEEL = "#aeb3b9"
INOX = "#b9bec3"
PAPER = "#f1ede1"
WOOD = "#c79a68"
WALNUT = "#7a5236"


def star_outline(r: float, inner: float = 0.45, points: int = 5) -> list:
    return [((r if k % 2 == 0 else r * inner) * math.sin(math.pi * k / points),
             (r if k % 2 == 0 else r * inner) * math.cos(math.pi * k / points)) for k in range(points * 2 - 1, -1, -1)]


def star(m, r: float, at, mat: str = "OF_brass", color: str = "#e3b23c", width: float = 0.02, rot=(0, 0, 0)) -> None:
    m.extrude(star_outline(r), width, at, mat, color, r=min(0.004, width * 0.2), rot=rot, seg=1)


def price(m, text: str, at, rot=(0, 0, 0), color: str = "#ffd84a", size: float = 0.05) -> None:
    """Étiquette de prix fluo écrite au gros feutre."""
    m.box((size * 1.9, size, 0.0015), at, "OF_matte", color, rot=rot, r=0.0)
    with m.push(at, rot):
        m.text(text, size * 0.52, (0, 0, 0.0012), "OF_matte", "#1b1b1d", depth=0.0002)


def lines(m, width: float, count: int, step: float, at, rot=(0, 0, 0), color: str = "#5d5a52") -> None:
    """Fausses lignes de texte."""
    with m.push(at, rot):
        for k in range(count):
            w = width * (0.72 + 0.28 * math.sin(k * 12.9))
            m.tile(w, step * 0.34, (-(width - w) / 2, -step * k, 0.0006), "OF_matte", color)


def gpu_lite(m, at, rot=(0, 0, 0), tone: str = "#25282d", glow: str = "#59d8ff", fans: int = 3) -> None:
    """Carte graphique d'étalage : ventilateurs vers +z, longueur selon x."""
    length = 0.09 + 0.078 * fans
    with m.push(at, rot):
        m.box((length, 0.115, 0.018), (0, 0, -0.018), "OF_metal", "#7d838a", r=0.0)
        m.box((length, 0.118, 0.026), (0, 0, 0.0), "OF_satin", tone, r=0.006, seg=2)
        m.box((length - 0.004, 0.114, 0.003), (0, 0, -0.0285), "OF_metal", shade(tone, 1.3), r=0.0)
        pitch = (length - 0.03) / fans
        for k in range(fans):
            x = -length / 2 + 0.015 + pitch * (k + 0.5)
            m.cyl(0.036, 0.002, (x, 0, 0.0135), "OF_matte", "#060607", axis="z", seg=24, bevel=0)
            m.torus(0.0365, 0.002, (x, 0, 0.0135), "OF_satin", shade(tone, 1.5), axis="z", seg=24, ring=5)
            for j in range(9):
                a = 2 * math.pi * j / 9
                m.box((0.022, 0.009, 0.001), (x + 0.022 * math.cos(a), 0.022 * math.sin(a), 0.0155), "OF_satin", shade(tone, 1.25),
                      rot=(24, 0, math.degrees(a)), r=0.0)
            m.cyl(0.0105, 0.004, (x, 0, 0.0155), "OF_satin", shade(tone, 0.9), axis="z", seg=14, bevel=0)
        for k in range(1, fans):
            m.tile(0.003, 0.08, (-length / 2 + 0.015 + pitch * k, 0, 0.0137), "OF_glow", glow, rot=(0, 0, 20))
        m.box((0.0015, 0.125, 0.042), (-length / 2 - 0.001, 0, -0.008), "OF_metal", STEEL, r=0.0)
        m.box((0.085, 0.008, 0.0016), (-0.02, -0.062, -0.026), "OF_brass", "#c9a050", r=0.0)


def parcel(m, size, at, turn: float = 0.0, tone: str = "#c4a27a", kind: int = 0) -> None:
    """Colis scotché avec son bordereau ; `at` est au centre de sa base."""
    w, h, d = size
    with m.push(at, (0, turn, 0)):
        m.box((w, h, d), (0, h / 2, 0), "OF_cardboard", tone, r=0.004, seg=1)
        tape = ("#d9c69c", "#ff7a1a", "#c9b58c", "#c23b34")[kind % 4]
        band = min(0.05, w * 0.2)
        m.tile(w * 1.001, band, (0, h + 0.0008, 0), "OF_satin", tape, rot=(-90, 0, 0))
        m.tile(band, h * 0.3, (w / 2 + 0.0008, h * 0.85, 0), "OF_satin", tape, rot=(0, 90, 0))
        m.tile(band, h * 0.3, (-w / 2 - 0.0008, h * 0.85, 0), "OF_satin", tape, rot=(0, -90, 0))
        lw, lh = min(0.13, w * 0.45), min(0.09, h * 0.5)
        x, y = -w * 0.18, h * 0.5
        m.tile(lw, lh, (x, y, d / 2 + 0.001), "OF_matte", PAPER)
        for k in range(9):
            m.tile(lw * 0.045 * (1 + (k * 7 % 3) * 0.4), lh * 0.34, (x - lw * 0.38 + lw * 0.095 * k, y - lh * 0.22, d / 2 + 0.0016), "OF_matte", "#1b1b1d")
        for k in range(3):
            m.tile(lw * (0.75 - 0.15 * k), lh * 0.07, (x - lw * 0.06 * k, y + lh * (0.34 - 0.14 * k), d / 2 + 0.0016), "OF_matte", "#55585e")
        if kind == 1 and w > 0.25 and h > 0.2:
            m.text("FRAGILE", min(0.05, w * 0.14), (w * 0.16, h * 0.18, d / 2 + 0.001), "OF_matte", "#c23b34", rot=(0, 0, 6), depth=0.0002)


def lightbox(m, size, at, face: str, frame: str = BLACK, rot=(0, 0, 0)) -> None:
    """Caisson lumineux : cadre et face diffusante vers +z."""
    w, h, d = size
    with m.push(at, rot):
        m.box((w, h, d), (0, 0, 0), "OF_metal", frame, r=0.006)
        m.tile(w - 0.03, h - 0.03, (0, 0, d / 2 + 0.001), "OF_glow", face)


def spot(m, at, turn: float = 0.0, tilt: float = 40.0, color: str = "#fff1d6") -> None:
    """Spot orientable suspendu à un rail (tête sous `at`)."""
    with m.push(at, (0, turn, 0)):
        m.cyl(0.006, 0.06, (0, -0.03, 0), "OF_metal", BLACK, seg=8, bevel=0)
        with m.push((0, -0.08, 0), (90 - tilt, 0, 0)):
            m.cyl(0.032, 0.11, (0, 0, 0.0), "OF_satin", BLACK, seg=18)
            m.cyl(0.027, 0.002, (0, -0.0555 if tilt < 0 else -0.056, 0), "OF_glow", color, seg=18, bevel=0)


def magazine(m, at, rot, tone: str, title: str, accent: str = "#ffffff", w: float = 0.16, h: float = 0.215) -> None:
    with m.push(at, rot):
        m.box((w, h, 0.004), (0, 0, 0), "OF_gloss", tone, r=0.0)
        m.text(title, w * 0.2 if len(title) < 9 else w * 1.55 / len(title), (0, h * 0.37, 0.0024), "OF_matte", accent, depth=0.0001)
        m.tile(w * 0.66, h * 0.42, (0.0, -h * 0.02, 0.0024), "OF_matte", shade(tone, 0.62))
        m.cyl(w * 0.15, 0.0004, (0.01, 0.02, 0.0028), "OF_matte", "#e0b48c", axis="z", seg=12, bevel=0)
        m.tile(w * 0.42, h * 0.14, (0.01, -h * 0.17, 0.0029), "OF_matte", shade(accent, 0.8))
        lines(m, w * 0.7, 2, h * 0.07, (0, -h * 0.34, 0.0024), color=accent)


def garment(m, at, kind: str, tone: str, turn: float = 0.0) -> None:
    """Vêtement sur cintre, `at` = crochet ; de face vers +z."""
    with m.push(at, (0, turn, 0)):
        m.torus(0.016, 0.0022, (0, -0.012, 0), "OF_chrome", STEEL, axis="z", seg=14, ring=5, arc=260)
        m.tube([(-0.2, -0.13, 0), (0, -0.055, 0), (0.2, -0.13, 0)], 0.006, "OF_oak", "#b98a5a", seg=6)
        length = {"costume": 0.78, "robe": 1.15, "chemise": 0.72, "housse": 1.2, "manteau": 1.05}[kind]
        rows = []
        for k in range(9):
            t = k / 8
            y = -0.07 - length * t
            if t == 0:
                w, d = 0.06, 0.03
            else:
                w = 0.215 + (0.02 if kind != "robe" else 0.12 * t * t) * t - 0.02 * math.sin(math.pi * min(1, t * 1.6))
                d = 0.05 + 0.02 * t
            if k == 1:
                y = -0.135
            rows.append([(w * math.cos(a) * (1 + 0.03 * math.sin(a * 6 + t * 3) * t), y, d * math.sin(a) * (1 + 0.16 * math.sin(a * 5) * t))
                         for a in [2 * math.pi * j / 20 for j in range(20)]])
        fabric = "OF_glass" if kind == "housse" else "OF_fabric"
        m.loft(rows, mat=fabric, color=tone, sharp=70)
        if kind == "housse":
            m.loft([[(x * 0.9, y - 0.01, z * 0.6) for x, y, z in ring] for ring in rows[:7]], mat="OF_fabric", color=shade(tone, 0.35), sharp=70)
            m.tile(0.1, 0.07, (0.03, -0.35, 0.075), "OF_matte", "#ffd84a", rot=(0, 0, 4))
        if kind in ("costume", "manteau", "chemise"):
            for s in (-1, 1):
                m.tube([(s * 0.2, -0.15, 0), (s * 0.255, -0.36, 0.012), (s * 0.25, -0.14 - length * 0.78, 0.02)], 0.042, fabric, shade(tone, 0.93), seg=9, smooth=4)
                m.extrude([(0, 0), (s * 0.07, -0.05), (s * 0.05, -0.2), (0, -0.3)][::s], 0.006, (0, -0.09, 0.056), fabric, shade(tone, 1.18), r=0.0)
            for k in range(3):
                m.cyl(0.006, 0.004, (0.0, -0.42 - 0.09 * k, 0.066), "OF_satin", shade(tone, 0.5), axis="z", seg=8)
            if kind == "costume":
                m.extrude([(-0.02, 0), (0.02, 0), (0.014, -0.24), (0, -0.27), (-0.014, -0.24)][::-1], 0.004, (0, -0.1, 0.064), "OF_fabric", "#b8332f", r=0.0)


def bottle(m, at, tone: str, cap: str, h: float = 0.24, r: float = 0.03) -> None:
    m.lathe([(0, 0), (r, 0.002), (r, h * 0.62), (r * 0.4, h * 0.85), (r * 0.4, h * 0.93)], at, "OF_gloss", tone, seg=12)
    m.cyl(r * 0.46, h * 0.09, (at[0], at[1] + h * 0.96, at[2]), "OF_satin", cap, seg=10, bevel=0)
    m.cyl(r * 1.02, h * 0.26, (at[0], at[1] + h * 0.34, at[2]), "OF_matte", PAPER, seg=12, bevel=0, caps=False)


def can(m, at, tone: str) -> None:
    m.cyl(0.031, 0.112, (at[0], at[1] + 0.058, at[2]), "OF_metal", tone, seg=12, bevel=0.004)
    m.cyl(0.0312, 0.03, (at[0], at[1] + 0.06, at[2]), "OF_satin", shade(tone, 1.6), seg=12, bevel=0, caps=False)


def terminal(m, at, turn: float = 0.0) -> None:
    """Terminal de paiement."""
    with m.push(at, (0, turn, 0)):
        m.box((0.085, 0.035, 0.17), (0, 0.03, 0), "OF_satin", DARK, rot=(14, 0, 0), r=0.01)
        m.tile(0.066, 0.05, (0, 0.0585, -0.045), "OF_glow", "#a9d8c9", rot=(-76, 0, 0))
        for i in range(3):
            for j in range(4):
                m.box((0.017, 0.004, 0.012), (-0.022 + 0.022 * i, 0.048 - 0.0045 * j, 0.0 + 0.018 * j), "OF_rubber",
                      ("#c9ccd0", "#c9ccd0", "#c9ccd0") [i] if j < 3 else ("#c23b34", "#e2b63a", "#3f8f52")[i], rot=(14, 0, 0), r=0.0)


def register(m, at, turn: float = 0.0, tone: str = DARK, screen: str = "#2c6fd0") -> None:
    """Caisse tactile avec son tiroir ; l'écran du vendeur regarde vers −z."""
    with m.push(at, (0, turn, 0)):
        m.box((0.4, 0.09, 0.4), (0, 0.045, 0), "OF_satin", tone, r=0.008)
        m.box((0.36, 0.06, 0.004), (0, 0.045, -0.202), "OF_satin", shade(tone, 1.4), r=0.002)
        m.cyl(0.02, 0.14, (0, 0.15, 0.02), "OF_metal", STEEL, seg=14)
        with m.push((0, 0.27, 0.0), (-20, 0, 0)):
            m.box((0.34, 0.24, 0.026), (0, 0, 0), "OF_satin", tone, r=0.008)
            m.tile(0.31, 0.21, (0, 0, -0.0135), "OF_glow", shade(screen, 0.3), rot=(0, 180, 0))
            m.text("À PAYER", 0.03, (0, 0.06, -0.0145), "OF_glow", "#ffffff", rot=(0, 180, 0), depth=0.0003)
            m.text("404,00 €", 0.058, (0, 0.0, -0.0145), "OF_glow", "#ffffff", rot=(0, 180, 0), depth=0.0003)
            m.text("(hors remords)", 0.026, (0, -0.06, -0.0145), "OF_glow", screen, rot=(0, 180, 0), depth=0.0003)
        m.box((0.16, 0.06, 0.02), (0, 0.18, 0.045), "OF_satin", tone, r=0.005)
        m.text("404,00 €", 0.024, (0, 0.18, 0.0555), "OF_glow", "#6bffa8", depth=0.0003)


def baseboard(m, width: float, depth: float, h: float = 0.08) -> None:
    m.box((width, h, depth), (0, h / 2, 0), "OF_matte", BLACK, r=0.002, seg=1)
