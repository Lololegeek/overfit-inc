"""Buzz & Buzzwords : accueil courbe, mur à idées, plateau podcast, mur végétal."""

from __future__ import annotations

import math

from kit import shade
from registry import model
from shop_kit import BLACK, DARK, INOX, PAPER, STEEL, lines, register, terminal

YELLOW = "#fee440"
PINK = "#ff4a9a"


@model("shops")
def buzz_counter(m) -> None:
    """Banque d'accueil arrondie, tasseaux de chêne et néon SYNERGIE."""
    for x, w in ((0.0, 2.3),):
        m.box((w, 1.0, 0.6), (x, 0.52, -0.02), "OF_satin", "#f7f4ee", r=0.01)
    for s in (-1, 1):
        m.cyl(0.3, 1.0, (s * 1.15, 0.52, -0.02), "OF_satin", "#f7f4ee", seg=32, bevel=0.01)
        for k in range(9):
            a = math.radians(-90 + 180 * k / 8)
            m.box((0.03, 0.9, 0.03), (s * (1.15 + 0.31 * math.cos(a)), 0.55, -0.02 + 0.31 * math.sin(a)), "OF_oak", "#d8b084", rot=(0, -s * math.degrees(a), 0), r=0.004, seg=1)
    for k in range(38):
        m.box((0.03, 0.9, 0.03), (-1.13 + 0.061 * k, 0.55, 0.29), "OF_oak", "#d8b084", r=0.004, seg=1)
    m.box((2.3, 0.08, 0.5), (0, 0.04, -0.02), "OF_matte", BLACK, r=0.0)
    m.box((2.36, 0.05, 0.76), (0, 1.045, 0), "OF_marble", "#f4f2ee", r=0.012, seg=3)
    for s in (-1, 1):
        m.cyl(0.38, 0.05, (s * 1.18, 1.045, 0), "OF_marble", "#f4f2ee", seg=36, bevel=0.01)
    m.text("SYNERGIE", 0.34, (0, 0.58, 0.325), "OF_glow", "#ffd23f", depth=0.012)
    m.tube([(-0.95, 0.3, 0.32), (0.95, 0.3, 0.32)], 0.012, "OF_glow", PINK, seg=8)
    register(m, (0.95, 1.07, -0.06), 0, "#f0ede6", PINK)
    terminal(m, (0.62, 1.07, 0.2))
    # Badges, bonbons, trophée du « Meilleur meilleur ».
    for k in range(7):
        m.box((0.085, 0.006, 0.055), (-0.35 + 0.05 * k, 1.074 + 0.004 * k, 0.2 + 0.01 * (k % 2)), "OF_gloss", (YELLOW, PINK, "#59d8ff")[k % 3], rot=(0, 24 * k, 0), r=0.001, seg=1)
    m.lathe([(0, 0), (0.06, 0), (0.11, 0.07), (0.105, 0.07), (0.055, 0.008), (0, 0.008)], (-0.75, 1.07, 0.12), "OF_glass", "#dcecea", seg=26)
    for k in range(18):
        m.ball(0.017, (-0.75 + 0.05 * math.cos(k * 2.4) * (k / 18) ** 0.5, 1.09 + 0.002 * k, 0.12 + 0.05 * math.sin(k * 2.4) * (k / 18) ** 0.5), "OF_gloss", (YELLOW, PINK, "#59d8ff", "#7dff9a")[k % 4], seg=8)
    m.box((0.1, 0.05, 0.1), (-1.15, 1.095, 0), "OF_oak", "#7a5236", r=0.004)
    m.extrude([(-0.05, 0), (0.05, 0), (0.09, 0.16), (0.02, 0.13), (0, 0.22), (-0.02, 0.13), (-0.09, 0.16)], 0.03, (-1.15, 1.12, 0), "OF_brass", "#e3b23c", r=0.004)


@model("shops")
def idea_wall(m) -> None:
    """Mur de post-it : tout est relié à « IA »."""
    m.grounded = False
    m.box((3.0, 1.7, 0.03), (0, 0.85, 0.02), "OF_gloss", "#fbfbf8", r=0.004)
    for s in (0, 1):
        m.box((3.04, 0.03, 0.045), (0, 1.7 * s, 0.022), "OF_metal", INOX, r=0.004)
        m.box((0.03, 1.72, 0.045), (-1.51 + 3.02 * s, 0.85, 0.022), "OF_metal", INOX, r=0.004)
    words = ("SYNERGIE", "WEB 7", "DISRUPT", "PIVOT", "AGILE", "ROI ?", "VIRAL", "SCALE", "HYPE", "DEEP", "360°", "NFT ?", "LEAN", "GROWTH", "WOW", "FLUX", "META", "CLOUD", "NO CODE", "NO IDÉE", "BUZZ", "CHAT", "PIVOT 2", "HUM.")
    spots = []
    for k, word in enumerate(words):
        a, r = 0.4 + k * 2.4, 0.34 + 0.043 * k
        x, y = max(-1.36, min(1.36, 1.45 * r * math.cos(a))), max(0.14, min(1.56, 0.85 + 0.68 * r * math.sin(a)))
        if abs(x) < 0.36 and abs(y - 0.85) < 0.22:
            x += 0.5 if x > 0 else -0.5
        turn = m.random.uniform(-9, 9)
        tone = ("#ffe27a", "#ff9fb8", "#a9d4ff", "#b8f0a0", "#ffc48a")[k % 5]
        m.box((0.17, 0.17, 0.002), (x, y, 0.038 + 0.0012 * (k % 4)), "OF_matte", tone, rot=(-5, 0, turn), r=0.0)
        with m.push((x, y, 0.0395 + 0.0012 * (k % 4)), (-5, 0, turn)):
            m.text(word, 0.045 if len(word) < 6 else 0.032, (0, 0.03, 0), "OF_matte", "#1b1b3d", depth=0.0006)
            lines(m, 0.11, 2, 0.026, (0, -0.02, 0.0003), color="#5a5a7a")
        spots.append((x, y))
    for k in range(0, len(spots), 2):
        x, y = spots[k]
        m.tube([(0, 0.85, 0.042), (x * 0.5 + 0.1 * math.sin(k), 0.85 + (y - 0.85) * 0.5 + 0.06, 0.046), (x, y + 0.07, 0.05)], 0.0028, "OF_fabric", "#c2324a", seg=4, smooth=4)
        m.ball(0.011, (x, y + 0.07, 0.05), "OF_gloss", "#c2324a", seg=8)
    m.cyl(0.24, 0.006, (0, 0.85, 0.05), "OF_gloss", YELLOW, axis="z", seg=40, bevel=0.001)
    m.text("IA", 0.24, (0, 0.89, 0.053), "OF_satin", "#1b1b1d", depth=0.002)
    m.text("(on verra après)", 0.045, (0, 0.72, 0.053), "OF_satin", "#1b1b1d", depth=0.0006)


@model("shops")
def buzz_neon(m) -> None:
    """Grand néon mural de motivation, une lettre grillée."""
    m.grounded = False
    m.text("DISRUPTER", 0.42, (0, 0.72, 0.05), "OF_glow", PINK, depth=0.01)
    m.text("LA DISRUPTI", 0.3, (-0.14, 0.34, 0.05), "OF_glow", "#ffd23f", depth=0.01)
    m.text("ON", 0.3, (1.02, 0.34, 0.05), "OF_satin", "#6d6a58", depth=0.01)
    m.tube([(-1.2, 0.1, 0.05), (1.25, 0.1, 0.05)], 0.012, "OF_glow", "#59d8ff", seg=8)
    for x in (-1.0, 0.0, 1.0):
        for y in (0.12, 0.98):
            m.cyl(0.007, 0.05, (x, y, 0.025), "OF_metal", STEEL, axis="z", seg=8)
    m.box((2.5, 0.02, 0.03), (0, 0.53, 0.015), "OF_metal", DARK, r=0.0)


def leaf(m, at, rot, size: float, tone: str) -> None:
    with m.push(at, rot):
        m.extrude([(0, 0), (0.22 * size, 0.25 * size), (0.26 * size, 0.55 * size), (0, size), (-0.26 * size, 0.55 * size), (-0.22 * size, 0.25 * size)], 0.0012, (0, 0, 0), "OF_leaf", tone, r=0.0)


@model("shops")
def plant_wall(m) -> None:
    """Mur végétal : mousse, fougères et feuilles ; l'arrosage est un tableur."""
    m.grounded = False
    m.box((2.4, 1.9, 0.08), (0, 0.95, 0.05), "OF_metal", DARK, r=0.006)
    m.grid(2.34, 1.84, lambda u, v: 0.02 + 0.02 * math.sin(u * 17) * math.cos(v * 13), (0, 0.95, 0.09), "OF_fabric", "#3a5a2a", n=20, rot=(90, 0, 0))
    greens = ("#4f7d33", "#6b9a3f", "#3c6b3a", "#86ad4a", "#2f5a3a", "#a3b85a")
    for k in range(760):
        x, y = m.random.uniform(-1.14, 1.14), m.random.uniform(0.04, 1.86)
        zone = int(3 + 2.2 * math.sin(x * 2.3 + 1) + 1.6 * math.cos(y * 3.1)) % 6
        size = (0.1, 0.17, 0.13, 0.09, 0.21, 0.12)[zone] * m.random.uniform(0.8, 1.25)
        leaf(m, (x, y, 0.1 + m.random.uniform(0, 0.03)), (m.random.uniform(-80, -30), m.random.uniform(-35, 35), 180 + m.random.uniform(-55, 55)), size, shade(greens[zone], m.random.uniform(0.8, 1.2)))
    m.text("NATURE", 0.26, (0, 1.05, 0.21), "OF_glow", "#fff6d8", depth=0.012)
    m.text("(TM)", 0.1, (0.74, 1.14, 0.21), "OF_glow", "#fff6d8", depth=0.008)


@model("shops")
def podcast_desk(m) -> None:
    """Plateau du podcast « Pivot de vue », deux micros et zéro auditeur."""
    m.cyl(0.72, 0.04, (0, 0.74, 0), "OF_oak", "#c79a68", seg=48, bevel=0.01)
    m.cyl(0.06, 0.7, (0, 0.38, 0), "OF_metal", BLACK, seg=20)
    m.cyl(0.36, 0.025, (0, 0.013, 0), "OF_metal", BLACK, seg=36)
    for s in (-1, 1):
        with m.push((0, 0, 0), (0, 90 - 90 * s, 0)):
            m.cyl(0.035, 0.04, (0.5, 0.78, -0.28), "OF_metal", BLACK, seg=16)
            m.tube([(0.5, 0.78, -0.28), (0.52, 1.05, -0.3), (0.38, 1.2, -0.05)], 0.008, "OF_metal", BLACK, seg=8)
            m.cyl(0.028, 0.13, (0.38, 1.13, -0.03), "OF_metal", DARK, seg=18, rot=(12, 0, 0))
            m.ball((0.075, 0.09, 0.075), (0.38, 1.07, -0.02), "OF_fabric", (PINK, YELLOW)[s > 0], seg=18)
            m.torus(0.075, 0.009, (0.42, 0.79, 0.3), "OF_satin", BLACK, seg=24, ring=8, arc=360)
            for q in (-1, 1):
                m.cyl(0.036, 0.03, (0.42 + q * 0.07, 0.79, 0.3), "OF_leather", BLACK, axis="x", seg=18)
            m.lathe([(0, 0), (0.035, 0), (0.04, 0.09), (0.036, 0.09), (0.03, 0.008), (0, 0.008)], (0.24, 0.76, 0.42), "OF_gloss", "#f4f1e6", seg=18)
    m.box((0.36, 0.06, 0.24), (0, 0.79, 0), "OF_satin", DARK, r=0.008)
    for i in range(6):
        m.box((0.012, 0.012, 0.022), (-0.13 + 0.052 * i, 0.826, 0.05 - 0.018 * (i * 5 % 4)), "OF_satin", PAPER, r=0.002, seg=1)
        m.tile(0.006, 0.12, (-0.13 + 0.052 * i, 0.8206, 0.02), "OF_matte", BLACK, rot=(-90, 0, 0))
        m.cyl(0.01, 0.014, (-0.13 + 0.052 * i, 0.827, -0.07), "OF_gloss", (YELLOW, PINK, "#59d8ff")[i % 3], seg=10)
    m.box((0.42, 0.13, 0.05), (0, 0.9, -0.2), "OF_satin", BLACK, rot=(-8, 0, 0), r=0.01)
    m.text("ON AIR", 0.075, (0, 0.9, -0.1735), "OF_glow", "#ff4a3a", rot=(-8, 0, 0), depth=0.0005)


@model("shops")
def buzz_window(m) -> None:
    """Étalage : mégaphone géant et mots à la mode empilés."""
    m.box((2.2, 0.12, 0.6), (0, 0.06, 0), "OF_satin", "#f7f4ee", r=0.01)
    with m.push((-0.55, 0.72, 0), (0, 0, 90 + 22)):
        m.lathe([(0.0, 0.42), (0.1, 0.42), (0.1, 0.3), (0.12, 0.2), (0.2, -0.1), (0.36, -0.38), (0.38, -0.38), (0.34, -0.34), (0.18, -0.08), (0.0, 0.2)][::-1], (0, 0, 0), "OF_gloss", PINK, seg=36)
        m.torus(0.37, 0.018, (0, -0.38, 0), "OF_satin", "#f7f4ee", seg=36, ring=8)
        m.cyl(0.1, 0.09, (0, 0.46, 0), "OF_satin", BLACK, seg=24)
    m.cyl(0.02, 0.46, (-0.5, 0.35, 0), "OF_chrome", STEEL, seg=12)
    for k, (word, tone, ink, turn) in enumerate((("SYNERGIE", YELLOW, "#1b1b1d", 2), ("AGILE", "#59d8ff", "#1b1b1d", -4), ("DISRUPT", PINK, "#ffffff", 5), ("IA", "#1b1b1d", YELLOW, -8))):
        w = 0.16 * len(word) * 0.72 + 0.14
        m.box((w, 0.22, 0.22), (0.58, 0.232 + 0.222 * k, 0), "OF_gloss", tone, rot=(0, turn, 0), r=0.008)
        with m.push((0.58, 0.232 + 0.222 * k, 0), (0, turn, 0)):
            m.text(word, 0.16, (0, 0, 0.1105), "OF_satin", ink, depth=0.002)
