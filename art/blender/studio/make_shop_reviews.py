"""Faux Avis & Fils : ferme à téléphones, machine à étoiles, fichier des avis."""

from __future__ import annotations

import math

from kit import shade
from registry import model
from shop_kit import BLACK, DARK, PAPER, STEEL, WALNUT, lines, register, star, terminal

VIOLET = "#5a2f86"
GOLD = "#e3b23c"
FIVE = (-2, -1, 0, 1, 2)


@model("shops")
def reviews_counter(m) -> None:
    """Accueil notarial : noyer, laiton, cinq étoiles en façade."""
    m.box((3.1, 1.0, 0.62), (0, 0.52, -0.02), "OF_oak", WALNUT, r=0.008)
    m.box((3.14, 0.1, 0.66), (0, 0.05, -0.02), "OF_oak", shade(WALNUT, 0.7), r=0.006)
    m.box((3.24, 0.05, 0.8), (0, 1.045, 0), "OF_marble", "#efeae0", r=0.012, seg=3)
    for k in range(5):
        x = -1.24 + 0.62 * k
        m.box((0.56, 0.74, 0.02), (x, 0.54, 0.295), "OF_oak", shade(WALNUT, 1.12), r=0.008)
        m.box((0.44, 0.6, 0.02), (x, 0.54, 0.31), "OF_leather", VIOLET, r=0.01)
        star(m, 0.15, (x, 0.54, 0.335), width=0.03)
    m.box((3.12, 0.012, 0.012), (0, 1.005, 0.3), "OF_brass", GOLD, r=0.0)
    register(m, (1.15, 1.07, -0.06), 0, "#3a2a20", "#7b4fd0")
    terminal(m, (0.82, 1.07, 0.2))
    # Sonnette, plume, tampon « AUTHENTIQUE », registre ouvert.
    m.lathe([(0, 0), (0.05, 0), (0.05, 0.008), (0.044, 0.012), (0.036, 0.034), (0.014, 0.046), (0, 0.048)], (0.45, 1.07, 0.24), "OF_brass", GOLD, seg=24)
    m.cyl(0.006, 0.02, (0.45, 1.126, 0.24), "OF_brass", GOLD, seg=10)
    for s in (-1, 1):
        m.grid(0.24, 0.32, lambda u, v, s=s: 0.012 * (1 - (u * s * 0.5 + 0.5) ** 2) + 0.012, (-0.35 + s * 0.12, 1.07, 0.04), "OF_matte", PAPER, n=6, thickness=0.004)
        lines(m, 0.18, 9, 0.026, (-0.35 + s * 0.125, 1.0885, -0.07), rot=(-90, 0, 0), color="#3a3a5a")
    m.box((0.52, 0.012, 0.36), (-0.35, 1.075, 0.04), "OF_leather", VIOLET, r=0.004)
    m.cyl(0.016, 0.06, (0.05, 1.12, 0.05), "OF_oak", WALNUT, seg=14)
    m.box((0.09, 0.02, 0.05), (0.05, 1.08, 0.05), "OF_rubber", "#7d1f22", r=0.004)
    m.box((0.3, 0.12, 0.012), (-1.0, 1.14, 0.18), "OF_brass", GOLD, rot=(-12, 8, 0), r=0.003)
    with m.push((-1.0, 1.14, 0.18), (-12, 8, 0)):
        m.text("GÉRARD", 0.05, (0, 0.022, 0.0065), "OF_matte", "#2a1d10", depth=0.0003)
        m.text("(vrai humain)", 0.028, (0, -0.03, 0.0065), "OF_matte", "#2a1d10", depth=0.0003)


@model("shops")
def phone_farm(m) -> None:
    """Quarante-huit téléphones qui adorent votre restaurant."""
    for x in (-1.1, 0.0, 1.1):
        for z in (0.04, 0.36):
            m.box((0.035, 2.2, 0.035), (x, 1.1, z), "OF_metal", DARK, r=0.002, seg=1)
    for j in range(6):
        y = 0.25 + 0.36 * j
        m.box((2.22, 0.025, 0.36), (0, y, 0.2), "OF_oak", "#c79a68", r=0.002, seg=1)
        for i in range(12):
            if (i * 5 + j * 3) % 17 == 0:
                continue
            x = -1.0 + 0.181 * i
            with m.push((x, y + 0.105, 0.24), (-16, 0, 0)):
                m.box((0.078, 0.162, 0.009), (0, 0, 0), "OF_gloss", BLACK, r=0.005, seg=1)
                tone = ("#ffffff", "#f3ecff", "#fff6da")[(i + j) % 3]
                m.tile(0.07, 0.15, (0, 0, 0.0052), "OF_glow", shade(tone, 0.55))
                m.cyl(0.013, 0.0003, (-0.018, 0.045, 0.0056), "OF_glow", ("#ff8a5a", "#59a8ff", "#7dff9a", "#ff6fb0")[(i * 3 + j) % 4], axis="z", seg=10, bevel=0)
                m.tile(0.026, 0.006, (0.014, 0.048, 0.0056), "OF_glow", "#3a3a55")
                for q in FIVE:
                    m.tile(0.0088, 0.0088, (q * 0.0118, 0.016, 0.0057), "OF_glow", "#ffb000", rot=(0, 0, 45))
                for q in range(3):
                    m.tile(0.05 - 0.01 * q, 0.004, (-0.004 * q, -0.012 - 0.012 * q, 0.0056), "OF_glow", "#55556f")
            m.box((0.05, 0.03, 0.05), (x, y + 0.028, 0.22), "OF_satin", "#dfe1e3", r=0.004, seg=1)
            m.tube([(x, y + 0.03, 0.2), (x + 0.02, y + 0.06, 0.1), (x + 0.03, y + 0.02, 0.05)], 0.0025, "OF_rubber", "#f0f0f0", seg=4, smooth=3)
        m.box((2.1, 0.03, 0.04), (0, y + 0.03, 0.05), "OF_satin", "#dfe1e3", r=0.003, seg=1)
    m.box((2.3, 0.26, 0.03), (0, 2.36, 0.1), "OF_satin", VIOLET, r=0.006)
    m.text("48 CLIENTS SATISFAITS", 0.13, (0, 2.39, 0.117), "OF_satin", "#ffd84a", depth=0.003)
    m.text("(tous nommés Gérard)", 0.055, (0, 2.285, 0.117), "OF_satin", "#e9dcff", depth=0.001)


@model("shops")
def star_machine(m) -> None:
    """Raffinerie : la haine entre en haut, cinq étoiles sortent en bas."""
    m.box((1.3, 1.0, 0.8), (0, 0.62, 0), "OF_metal", "#6a4a94", r=0.02, seg=3)
    for x in (-0.55, 0.55):
        for z in (-0.3, 0.3):
            m.cyl(0.04, 0.12, (x, 0.06, z), "OF_metal", DARK, seg=16)
    m.lathe([(0.1, 0.0), (0.13, 0.1), (0.4, 0.42), (0.42, 0.42), (0.42, 0.46), (0.39, 0.46), (0.12, 0.14), (0.1, 0.02)], (-0.25, 1.1, 0), "OF_metal", STEEL, seg=36)
    for k in range(18):
        a, r = k * 2.4, 0.07 * math.sqrt(k)
        m.box((0.2, 0.002, 0.14), (-0.25 + r * math.cos(a), 1.46 + 0.03 * (k % 4), r * math.sin(a)), "OF_matte", (PAPER, "#ffd9d0", "#ffeeb8")[k % 3], rot=(m.random.uniform(-40, 40), 50 * k, m.random.uniform(-40, 40)), r=0.0)
    m.text("1 ÉTOILE", 0.07, (-0.25, 1.33, 0.36), "OF_satin", "#c23b34", rot=(-42, 0, 0), depth=0.0005)
    # Tableau de bord, hublot, cheminée.
    m.box((0.62, 0.34, 0.03), (0.28, 0.9, 0.405), "OF_satin", DARK, r=0.006)
    for k, tone in enumerate(("#7dff9a", "#ffd23f", "#ff4a3a")):
        m.cyl(0.025, 0.02, (0.08 + 0.08 * k, 0.99, 0.425), "OF_glow", tone, axis="z", seg=16, bevel=0)
    m.cyl(0.075, 0.02, (0.45, 0.93, 0.425), "OF_gloss", PAPER, axis="z", seg=28)
    m.torus(0.077, 0.008, (0.45, 0.93, 0.434), "OF_brass", GOLD, axis="z", seg=28, ring=6)
    m.box((0.006, 0.06, 0.004), (0.468, 0.945, 0.437), "OF_matte", "#c23b34", rot=(0, 0, -38), r=0.0)
    m.text("SINCÉRITÉ", 0.03, (0.45, 0.825, 0.421), "OF_satin", PAPER, depth=0.0003)
    m.tube([(0.1, 0.82, 0.42), (0.1, 0.8, 0.52), (0.1, 0.92, 0.56)], 0.012, "OF_chrome", STEEL, seg=8)
    m.ball(0.028, (0.1, 0.93, 0.56), "OF_gloss", "#c23b34", seg=14)
    m.cyl(0.15, 0.02, (-0.34, 0.72, 0.402), "OF_metal", STEEL, axis="z", seg=32)
    m.cyl(0.12, 0.012, (-0.34, 0.72, 0.41), "OF_glow", "#ffb84a", axis="z", seg=32, bevel=0)
    star(m, 0.08, (-0.34, 0.72, 0.42), "OF_satin", "#7a4a10", 0.004)
    m.cyl(0.06, 0.7, (0.42, 1.45, -0.2), "OF_metal", STEEL, seg=20)
    m.cyl(0.085, 0.04, (0.42, 1.82, -0.2), "OF_metal", STEEL, seg=20)
    # Tapis de sortie et caisse d'étoiles.
    m.box((0.42, 0.24, 0.02), (0.28, 0.42, 0.402), "OF_matte", BLACK, r=0.0)
    m.box((0.38, 0.05, 0.6), (0.28, 0.33, 0.68), "OF_rubber", "#1b1c1f", r=0.02, seg=3, rot=(12, 0, 0))
    for k in range(3):
        star(m, 0.09, (0.24 + 0.04 * k, 0.42 - 0.04 * k, 0.5 + 0.2 * k), width=0.025, rot=(-78, 30 * k, 0))
    m.box((0.6, 0.02, 0.42), (0.28, 0.02, 1.12), "OF_planks", "#c9a878", r=0.0)
    for s in (-1, 1):
        m.box((0.6, 0.2, 0.02), (0.28, 0.11, 1.12 + s * 0.2), "OF_planks", "#c9a878", r=0.0)
        m.box((0.02, 0.2, 0.42), (0.28 + s * 0.29, 0.11, 1.12), "OF_planks", "#c9a878", r=0.0)
    for k in range(20):
        star(m, 0.085, (0.28 + m.random.uniform(-0.2, 0.2), 0.14 + 0.006 * k, 1.12 + m.random.uniform(-0.12, 0.12)), width=0.022, rot=(m.random.uniform(-120, -60), m.random.uniform(0, 72), m.random.uniform(-25, 25)))


@model("shops")
def review_files(m) -> None:
    """Grand fichier à tiroirs : 5 étoiles débordant, 1 étoile fermé à clé."""
    m.box((1.5, 2.0, 0.44), (0, 1.0, 0.23), "OF_oak", WALNUT, r=0.008)
    m.box((1.58, 0.05, 0.5), (0, 2.02, 0.24), "OF_oak", shade(WALNUT, 1.2), r=0.008)
    for j in range(9):
        stars = 5 - j // 2 if j < 8 else 1
        for i in range(6):
            x, y = -0.605 + 0.242 * i, 1.86 - 0.212 * j
            opened = (i, j) in ((1, 1), (4, 0), (2, 3))
            z = 0.62 if opened else 0.457
            m.box((0.226, 0.196, 0.018), (x, y, z), "OF_oak", shade(WALNUT, 1.16 if (i + j) % 2 else 1.05), r=0.005, seg=1)
            if opened:
                m.box((0.2, 0.15, 0.17), (x, y - 0.01, z - 0.09), "OF_oak", shade(WALNUT, 0.8), r=0.0)
                for q in range(6):
                    m.box((0.17, 0.1, 0.002), (x, y + 0.09, z - 0.03 - 0.024 * q), "OF_matte", (PAPER, "#ffeeb8")[q % 2], rot=(-8 + 3 * q, 0, 0), r=0.0)
            m.box((0.1, 0.045, 0.004), (x, y + 0.03, z + 0.01), "OF_brass", GOLD, r=0.0)
            m.tile(0.09, 0.034, (x, y + 0.03, z + 0.0126), "OF_matte", PAPER)
            for q in range(stars):
                m.tile(0.011, 0.011, (x + 0.016 * (q - (stars - 1) / 2), y + 0.03, z + 0.0132), "OF_matte", "#d08a00", rot=(0, 0, 45))
            m.torus(0.017, 0.0035, (x, y - 0.045, z + 0.014), "OF_brass", GOLD, axis="z", seg=12, ring=5, arc=180, rot=(90, 0, 180))
    m.box((1.46, 0.02, 0.02), (0, 0.27, 0.48), "OF_metal", STEEL, r=0.004)
    m.box((0.08, 0.1, 0.03), (0, 0.24, 0.5), "OF_brass", GOLD, r=0.008)
    m.torus(0.026, 0.006, (0, 0.295, 0.5), "OF_chrome", STEEL, axis="z", seg=16, ring=6)


@model("shops")
def reviews_stars(m) -> None:
    """Enseigne murale : cinq grandes étoiles rétroéclairées."""
    m.grounded = False
    m.box((2.9, 0.86, 0.03), (0, 0.43, 0.02), "OF_leather", VIOLET, r=0.01)
    for k in FIVE:
        star(m, 0.25, (k * 0.55, 0.52, 0.05), "OF_glow", "#8a5a10", 0.004)
        star(m, 0.23, (k * 0.55, 0.52, 0.075), width=0.03)
    m.text("« INCROYABLE, JE N'Y SUIS JAMAIS ALLÉ »", 0.085, (0, 0.13, 0.037), "OF_satin", "#ffd84a", depth=0.002)


@model("shops")
def reviews_window(m) -> None:
    """Étalage : trophée géant et téléphone de deux mètres."""
    m.cyl(0.55, 0.3, (-0.6, 0.15, 0), "OF_leather", VIOLET, seg=40)
    m.torus(0.55, 0.014, (-0.6, 0.3, 0), "OF_brass", GOLD, seg=40, ring=8)
    m.lathe([(0, 0.3), (0.17, 0.3), (0.17, 0.35), (0.05, 0.42), (0.045, 0.55), (0.2, 0.75), (0.26, 1.02), (0.25, 1.02), (0.18, 0.77), (0, 0.62)], (-0.6, 0, 0), "OF_brass", GOLD, seg=36)
    for s in (-1, 1):
        m.tube([(-0.6 + s * 0.22, 0.97, 0), (-0.6 + s * 0.36, 0.95, 0), (-0.6 + s * 0.34, 0.8, 0), (-0.6 + s * 0.19, 0.74, 0)], 0.014, "OF_brass", GOLD, seg=8, smooth=5)
    star(m, 0.2, (-0.6, 1.2, 0), width=0.05)
    m.box((0.86, 1.72, 0.07), (0.62, 0.88, -0.05), "OF_gloss", BLACK, rot=(-5, -8, 0), r=0.03, seg=4)
    with m.push((0.62, 0.88, -0.05), (-5, -8, 0)):
        m.tile(0.78, 1.6, (0, 0, 0.0358), "OF_glow", "#8f86a8")
        m.cyl(0.11, 0.001, (-0.24, 0.6, 0.0364), "OF_glow", "#ff8a5a", axis="z", seg=24, bevel=0)
        m.text("Gérard M.", 0.08, (0.1, 0.62, 0.0364), "OF_glow", "#1b1b2d", depth=0.0003)
        for k in FIVE:
            star(m, 0.06, (k * 0.13, 0.4, 0.038), "OF_glow", "#ffb000", 0.001)
        for k, words in enumerate(("Meilleur kebab", "de ma vie.", "Le garagiste est", "très propre.", "Dentiste au top.")):
            m.text(words, 0.078, (0, 0.2 - 0.12 * k, 0.0364), "OF_glow", "#1b1b2d", depth=0.0003)
        m.box((0.6, 0.13, 0.002), (0, -0.56, 0.037), "OF_glow", "#5a2f86", r=0.0)
        m.text("PUBLIER × 4000", 0.06, (0, -0.56, 0.0385), "OF_glow", "#ffffff", depth=0.0003)
