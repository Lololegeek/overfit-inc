"""Tabac, presse, blockchain : comptoir de buraliste, mur de paquets, presse."""

from __future__ import annotations

import math

from kit import shade
from registry import model
from shop_kit import BLACK, DARK, INOX, PAPER, STEEL, WALNUT, bottle, lightbox, lines, magazine, register, terminal

RED = "#b5241f"


@model("shops")
def tabac_counter(m) -> None:
    """Comptoir bois et laiton : confiseries devant, jeux à gratter sous verre."""
    m.box((3.1, 0.98, 0.6), (0, 0.51, -0.04), "OF_oak", WALNUT, r=0.006)
    m.box((3.06, 0.08, 0.58), (0, 0.04, -0.03), "OF_matte", BLACK, r=0.0)
    m.box((3.2, 0.045, 0.78), (0, 1.03, 0), "OF_oak", shade(WALNUT, 1.25), r=0.01, seg=3)
    m.tube([(-1.62, 0.96, 0.4), (1.62, 0.96, 0.4)], 0.014, "OF_brass", "#c9a050", seg=10)
    for s in (-1, 1):
        for k in range(2):
            m.box((0.05, 0.05, 0.1), (s * (0.5 + 0.9 * k), 0.96, 0.36), "OF_brass", "#c9a050", r=0.006)
    # Gradins de bonbons côté client.
    for j in range(3):
        y, z = 0.2 + 0.22 * j, 0.44 - 0.055 * j
        m.box((1.9, 0.012, 0.2), (-0.5, y, z - 0.05), "OF_metal", INOX, rot=(14, 0, 0), r=0.0)
        m.box((1.9, 0.045, 0.006), (-0.5, y + 0.008, z + 0.05), "OF_satin", "#ffd84a", r=0.0)
        for i in range(17):
            tone = ("#c23b34", "#2f7fd0", "#e2a63a", "#3f8f52", "#7b4fd0", "#e86aa0")[(i // 2 + j * 2) % 6]
            m.box((0.085, 0.11, 0.1), (-1.38 + 0.11 * i, y + 0.062, z - 0.06), "OF_gloss", tone, rot=(-14, 0, 0), r=0.004, seg=1)
            m.tile(0.07, 0.035, (-1.38 + 0.11 * i, y + 0.075, z - 0.004), "OF_matte", shade(tone, 1.5), rot=(-14, 0, 0))
    m.box((0.98, 0.7, 0.012), (1.02, 0.5, 0.27), "OF_gloss", "#1f2f6a", r=0.002)
    m.text("JEUX", 0.2, (1.02, 0.68, 0.278), "OF_satin", "#ffd23f", depth=0.002)
    m.text("À GRATTER", 0.13, (1.02, 0.52, 0.278), "OF_satin", "#ffffff", depth=0.002)
    m.text("(ET À REGRETTER)", 0.062, (1.02, 0.39, 0.278), "OF_satin", "#ff8a9a", depth=0.001)
    # Présentoir de tickets sous verre incliné.
    m.side([(-0.16, 0.0), (0.2, 0.0), (0.2, 0.06), (-0.16, 0.2)], 1.0, (-0.95, 1.053, 0.12), mat="OF_satin", color=DARK, r=0.004)
    for i in range(8):
        for j in range(3):
            tone = ("#ffd23f", "#ff5d8f", "#59d8ff", "#7dff9a", "#c86bff")[(i * 3 + j) % 5]
            with m.push((-0.95 - 0.43 + 0.123 * i, 1.187 - 0.0436 * (j - 1), 0.14 + 0.112 * (j - 1)), (-68.7, 0, 0)):
                m.box((0.1, 0.1, 0.001), (0, 0, 0.006), "OF_gloss", tone, r=0.0)
                m.tile(0.075, 0.03, (0, -0.02, 0.0072), "OF_metal", "#c9ccd0")
                m.text(("404", "BTC", "GPU", "NaN")[(i + j) % 4], 0.026, (0, 0.026, 0.0072), "OF_matte", "#1b1b1d", depth=0.0001)
    m.box((0.98, 0.004, 0.37), (-0.95, 1.2, 0.14), "OF_glass", "#dcecea", rot=(21.3, 0, 0), r=0.0)
    register(m, (0.35, 1.053, -0.08), 0, "#3a2a20", "#1f8f6a")
    terminal(m, (0.02, 1.053, 0.2))
    # Briquets, chewing-gums, terminal de crypto, coupelle de monnaie.
    m.box((0.3, 0.1, 0.12), (0.95, 1.1, 0.18), "OF_satin", BLACK, r=0.004)
    for i in range(9):
        for j in range(2):
            m.box((0.024, 0.08, 0.012), (0.83 + 0.03 * i, 1.16 + 0.02 * j, 0.21 - 0.05 * j), "OF_gloss", ("#c23b34", "#2f7fd0", "#e2a63a", "#3f8f52")[(i + j) % 4], r=0.003, seg=1)
            m.box((0.022, 0.016, 0.012), (0.83 + 0.03 * i, 1.207 + 0.02 * j, 0.21 - 0.05 * j), "OF_chrome", STEEL, r=0.0)
    m.lathe([(0, 0), (0.07, 0), (0.09, 0.02), (0.085, 0.02), (0.066, 0.006), (0, 0.006)], (0.66, 1.053, 0.25), "OF_brass", "#c9a050", seg=20)
    m.box((0.24, 0.3, 0.05), (1.36, 1.22, 0.02), "OF_satin", BLACK, rot=(-12, -14, 0), r=0.008)
    with m.push((1.36, 1.22, 0.02), (-12, -14, 0)):
        m.tile(0.21, 0.26, (0, 0, 0.0258), "OF_glow", "#0f1a2a")
        m.text("ICI ON PREND", 0.024, (0, 0.09, 0.0265), "OF_glow", "#ffffff", depth=0.0001)
        m.text("B ?", 0.07, (0, 0.02, 0.0265), "OF_glow", "#f7931a", depth=0.0002)
        m.text("(ON GARDE)", 0.024, (0, -0.07, 0.0265), "OF_glow", "#ff8a9a", depth=0.0001)


@model("shops")
def tabac_wall(m) -> None:
    """Mur de paquets derrière le comptoir, bandeau lumineux « TABAC »."""
    m.box((3.6, 2.3, 0.04), (0, 1.35, 0.03), "OF_satin", "#e9e5da", r=0.003)
    m.box((3.6, 0.85, 0.36), (0, 0.45, 0.19), "OF_oak", WALNUT, r=0.006)
    m.box((3.64, 0.03, 0.4), (0, 0.89, 0.2), "OF_oak", shade(WALNUT, 1.25), r=0.006)
    for k in range(6):
        m.box((0.56, 0.62, 0.014), (-1.5 + 0.6 * k, 0.46, 0.372), "OF_oak", shade(WALNUT, 1.12), r=0.006)
        m.ball(0.013, (-1.5 + 0.6 * k + 0.2, 0.66, 0.388), "OF_brass", "#c9a050", seg=10)
    lightbox(m, (3.6, 0.3, 0.16), (0, 2.44, 0.11), "#d4261f", BLACK)
    m.text("TABAC · PRESSE · BLOCKCHAIN", 0.15, (0, 2.44, 0.193), "OF_glow", "#ffffff", depth=0.002)
    for x in (-1.79, -0.9, 0.0, 0.9, 1.79):
        m.box((0.025, 1.4, 0.13), (x, 1.6, 0.11), "OF_metal", INOX, r=0.0)
    for j in range(7):
        y = 0.96 + 0.19 * j
        m.box((3.56, 0.008, 0.12), (0, y, 0.11), "OF_metal", INOX, rot=(10, 0, 0), r=0.0)
        m.tile(3.56, 0.026, (0, y - 0.004, 0.172), "OF_matte", "#f4f1e6")
        for i in range(40):
            x = -1.745 + 0.0895 * i
            if abs(abs(x) - 0.9) < 0.045 or abs(x) < 0.04 or abs(x) > 1.74 or (i * 7 + j * 5) % 23 == 0:
                continue
            tone = ("#6b6347", "#7a7050", "#5c573f")[(i // 5 + j) % 3]
            m.box((0.074, 0.118, 0.05), (x, y + 0.068, 0.115), "OF_satin", tone, r=0.0)
            m.tile(0.074, 0.056, (x, y + 0.097, 0.1405), "OF_matte", ("#c9a07a", "#a8483a", "#3a3a3c", "#8a9a6a")[(i * 3 + j) % 4])
            m.tile(0.05, 0.012, (x, y + 0.045, 0.1405), "OF_matte", "#e9e5da")
    m.box((3.5, 0.01, 0.02), (0, 2.27, 0.17), "OF_glow", "#fff1d6", r=0.0)
    for k in range(4):
        bottle(m, (-1.6 + 0.1 * k, 0.905, 0.3), ("#7a3d1c", "#3f5a2a", "#c9a050")[k % 3], BLACK, 0.26, 0.034)


TITLES = (("GPU HEBDO", "#c23b34", "#ffffff"), ("ELLE LOSS", "#e86aa0", "#ffffff"), ("TOKEN MAG", "#2f7fd0", "#ffd84a"), ("OVERFIT MATCH", "#1b1b1d", "#ff4a3a"),
          ("LE MONDE.JSON", "#efe9da", "#1b1b1d"), ("VOICI L'IA", "#ffd23f", "#c23b34"), ("GEO NEURAL", "#3f8f52", "#ffffff"), ("PROMPT & VOUS", "#7b4fd0", "#ffffff"),
          ("AUTO-ENCODEUR", "#c9692a", "#ffffff"), ("PICSOU CRYPTO", "#1f8f8a", "#ffd84a"), ("TELE Z-SCORE", "#e8483a", "#fff1d6"), ("SCIENCE & BIAIS", "#24406a", "#a9d8ff"))


@model("shops")
def press_rack(m) -> None:
    """Meuble de presse à gradins : douze titres, aucun vérifié."""
    m.box((1.9, 2.05, 0.04), (0, 1.05, 0.03), "OF_oak", shade(WALNUT, 1.2), r=0.004)
    for x in (-0.95, 0.95):
        m.side([(0.0, 0.0), (0.5, 0.0), (0.5, 0.3), (0.12, 2.06), (0.0, 2.06)], 0.035, (x, 0, 0), mat="OF_oak", color=WALNUT, r=0.004)
    lightbox(m, (1.9, 0.22, 0.12), (0, 2.18, 0.08), "#f4f1e6", BLACK)
    m.text("PRESSE (À VÉRIFIER)", 0.11, (0, 2.18, 0.142), "OF_satin", RED, depth=0.0015)
    for j in range(6):
        y, z = 0.32 + 0.29 * j, 0.44 - 0.062 * j
        m.box((1.86, 0.014, 0.12), (0, y, z - 0.03), "OF_oak", WALNUT, r=0.0)
        m.box((1.86, 0.05, 0.008), (0, y + 0.018, z + 0.03), "OF_glass", "#dcecea", r=0.0)
        for i in range(10):
            title, tone, ink = TITLES[(i // 2 + j * 5) % 12]
            magazine(m, (-0.815 + 0.181 * i, y + 0.118, z - 0.02), (-16, (i % 3 - 1) * 1.5, 0), tone, title, ink, 0.165, 0.222)
    m.box((1.86, 0.28, 0.42), (0, 0.15, 0.24), "OF_oak", WALNUT, r=0.004)
    for k in range(4):
        m.box((0.4, 0.09, 0.3), (-0.68 + 0.45 * k, 0.335, 0.33), "OF_matte", PAPER, rot=(0, (-1) ** k * 2, 0), r=0.004, seg=1)
        with m.push((-0.68 + 0.45 * k, 0.381, 0.33), (-90, (-1) ** k * 2, 0)):
            m.text(("LE FIGARAG", "LIBÉRATOKEN", "L'ÉQUIPE DEV", "OUEST-GRADIENT")[k], 0.042, (0, 0.1, 0.0006), "OF_matte", "#1b1b1d", depth=0.0001)
            m.tile(0.16, 0.12, (-0.08, -0.03, 0.0006), "OF_matte", "#8a8d92")
            lines(m, 0.15, 6, 0.02, (0.1, 0.03, 0.0002))


@model("shops")
def crypto_atm(m) -> None:
    """Distributeur de regrets : achète haut, vend bas, en un seul bouton."""
    m.side([(-0.32, 0.0), (0.32, 0.0), (0.32, 0.95), (0.2, 1.08), (0.12, 1.62), (-0.32, 1.62)], 0.62, mat="OF_satin", color="#23262b", r=0.012)
    m.side([(-0.28, 1.6), (0.2, 1.6), (0.26, 1.9), (-0.28, 1.9)], 0.66, mat="OF_satin", color="#f7931a", r=0.01)
    m.text("BITROIN", 0.13, (0, 1.78, 0.243), "OF_satin", "#ffffff", rot=(11, 0, 0), depth=0.003)
    m.text("DISTRIBUTEUR DE REGRETS", 0.036, (0, 1.67, 0.221), "OF_satin", "#ffffff", rot=(11, 0, 0), depth=0.001)
    with m.push((0, 1.35, 0.168), (-8.5, 0, 0)):
        m.box((0.46, 0.36, 0.02), (0, 0, 0), "OF_satin", BLACK, r=0.006)
        m.tile(0.42, 0.32, (0, 0, 0.0107), "OF_glow", "#0d1626")
        pts = [(-0.19, -0.02), (-0.14, 0.03), (-0.1, 0.01), (-0.05, 0.09), (-0.02, 0.07), (0.02, 0.12), (0.05, 0.02), (0.09, 0.04), (0.13, -0.09), (0.19, -0.13)]
        m.tube([(x, y, 0.0125) for x, y in pts], 0.004, "OF_glow", "#ff4a3a", seg=4)
        m.text("BTC : -87 %", 0.034, (-0.07, -0.12, 0.0115), "OF_glow", "#ff8a9a", depth=0.0002)
        m.text("BONNE IDÉE !", 0.028, (0.0, 0.14, 0.0115), "OF_glow", "#7dff9a", depth=0.0002)
    with m.push((0, 1.02, 0.262), (-47, 0, 0)):
        for i in range(4):
            for j in range(3):
                m.box((0.04, 0.03, 0.01), (-0.2 + 0.05 * i, 0.04 - 0.04 * j, 0.004), "OF_metal", STEEL, r=0.003, seg=1)
        m.cyl(0.045, 0.03, (0.15, 0.0, 0.01), "OF_gloss", "#c23b34", axis="z", seg=24)
        m.text("YOLO", 0.026, (0.15, 0.0, 0.0255), "OF_satin", "#ffffff", depth=0.0003)
    m.box((0.3, 0.02, 0.01), (0, 0.8, 0.323), "OF_matte", "#050506", r=0.0)
    m.tile(0.32, 0.012, (0, 0.82, 0.3225), "OF_glow", "#7dff9a")
    for k in range(3):
        m.box((0.13, 0.002, 0.08), (0.02 * k, 0.795 - 0.004 * k, 0.345), "OF_matte", "#8fae7a", rot=(12 + 8 * k, 6 * k, 0), r=0.0)
    m.vents(0.4, 0.2, (0, 0.3, 0.3205), 8)
    m.cyl(0.22, 0.03, (0, 2.12, -0.02), "OF_brass", "#e3b23c", axis="z", seg=40)
    m.torus(0.2, 0.012, (0, 2.12, 0.0), "OF_brass", "#c9922c", axis="z", seg=40, ring=8)
    m.text("B", 0.28, (0, 2.12, 0.0), "OF_brass", "#8a6420", depth=0.012)


@model("shops")
def scratch_table(m) -> None:
    """Mange-debout du gratteur : tickets perdants, pièce fétiche, café froid."""
    m.cyl(0.33, 0.035, (0, 1.07, 0), "OF_oak", shade(WALNUT, 1.2), seg=36, bevel=0.008)
    m.torus(0.333, 0.012, (0, 1.07, 0), "OF_brass", "#c9a050", seg=36, ring=8)
    m.cyl(0.03, 1.02, (0, 0.55, 0), "OF_metal", BLACK, seg=16)
    m.lathe([(0, 0), (0.24, 0), (0.24, 0.015), (0.06, 0.04), (0.03, 0.08), (0, 0.08)], mat="OF_metal", color=BLACK, seg=32)
    for k in range(11):
        a, r = k * 2.4, 0.06 + 0.017 * k
        tone = ("#ffd23f", "#ff5d8f", "#59d8ff", "#7dff9a", "#c86bff")[k % 5]
        m.box((0.075, 0.001, 0.1), (r * math.cos(a), 1.089 + 0.0012 * k, r * math.sin(a)), "OF_gloss", tone, rot=(0, 47 * k, 0), r=0.0)
        m.box((0.055, 0.0004, 0.035), (r * math.cos(a), 1.0898 + 0.0012 * k, r * math.sin(a)), "OF_matte", "#8d9095", rot=(0, 47 * k, 0), r=0.0)
    m.lathe([(0, 0), (0.03, 0), (0.038, 0.06), (0.035, 0.06), (0.028, 0.006), (0, 0.006)], (-0.2, 1.088, 0.1), "OF_gloss", "#f4f1e6", seg=18)
    m.cyl(0.033, 0.002, (-0.2, 1.138, 0.1), "OF_gloss", "#3a2214", seg=18, bevel=0)
    m.cyl(0.013, 0.003, (0.12, 1.107, 0.12), "OF_brass", "#c9a050", seg=16, bevel=0)
    m.box((0.34, 0.24, 0.01), (0, 1.3, -0.2), "OF_satin", "#1f2f6a", rot=(-8, 0, 0), r=0.003)
    m.text("99,7 % DES GAGNANTS", 0.026, (0, 1.34, -0.1995), "OF_satin", "#ffd23f", rot=(-8, 0, 0), depth=0.0002)
    m.text("ONT PERDU AVANT", 0.03, (0, 1.29, -0.1925), "OF_satin", "#ffffff", rot=(-8, 0, 0), depth=0.0002)
    m.cyl(0.006, 0.12, (0, 1.14, -0.21), "OF_metal", STEEL, seg=8)


@model("shops")
def postcard_spinner(m) -> None:
    """Tourniquet de cartes postales de datacenters."""
    m.cyl(0.02, 1.7, (0, 0.87, 0), "OF_metal", STEEL, seg=12)
    for k in range(4):
        with m.push(rot=(0, 90 * k + 45, 0)):
            m.box((0.3, 0.025, 0.04), (0.15, 0.03, 0), "OF_metal", STEEL, r=0.006)
    m.cyl(0.12, 0.05, (0, 1.76, 0), "OF_satin", RED, seg=24)
    for k in range(6):
        with m.push(rot=(0, 60 * k, 0)):
            for j in range(5):
                y = 0.55 + 0.23 * j
                m.box((0.17, 0.01, 0.03), (0, y - 0.065, 0.2), "OF_metal", STEEL, r=0.0)
                tone = ("#59a8d8", "#e2a63a", "#c86a8a", "#5fae7a", "#8a7ad0")[(k * 2 + j) % 5]
                m.box((0.15, 0.105, 0.006), (0, y, 0.2), "OF_gloss", tone, rot=(-8, 0, 0), r=0.0)
                m.extrude([(-0.07, -0.045), (0.07, -0.045), (0.07, -0.01), (0.03, 0.015), (-0.02, -0.005), (-0.07, 0.01)], 0.001, (0, y, 0.2045), "OF_matte", shade(tone, 0.55), r=0.0, rot=(-8, 0, 0))
                m.cyl(0.013, 0.0008, (0.04, y + 0.03, 0.1995), "OF_matte", "#fff1a8", axis="z", seg=12, bevel=0)
            m.tube([(0, 0.45, 0.02), (0, 0.45, 0.19), (0, 1.6, 0.19), (0, 1.6, 0.02)], 0.004, "OF_metal", STEEL, seg=5)


@model("shops")
def tabac_window(m) -> None:
    """Étalage : pipes de collection, magazines géants, ticket gagnant d'il y a longtemps."""
    m.box((2.3, 0.42, 0.55), (0, 0.21, 0), "OF_oak", WALNUT, r=0.006)
    for k in range(5):
        title, tone, ink = TITLES[(k * 5) % 12]
        magazine(m, (-0.9 + 0.45 * k, 0.68, -0.05 + 0.03 * (k % 2)), (-12, 8 - 4 * k, 0), tone, title, ink, 0.36, 0.49)
    m.box((1.5, 0.3, 0.012), (0, 1.35, -0.16), "OF_gloss", "#ffd23f", r=0.002)
    m.text("ICI, UN GAGNANT EN 1998", 0.088, (0, 1.4, -0.153), "OF_satin", RED, depth=0.001)
    m.text("(il ne vient plus)", 0.06, (0, 1.29, -0.153), "OF_satin", "#1b1b1d", depth=0.001)
    for s in (-0.7, 0.7):
        m.cyl(0.004, 1.3, (s, 2.1, -0.16), "OF_metal", STEEL, seg=6, bevel=0)
