"""Chez Kévin, GPU d'occasion : comptoir vitrine, mur de cartes, minage, atelier."""

from __future__ import annotations

import math

import pc_parts as pc
from kit import shade
from registry import model
from shop_kit import BLACK, DARK, PAPER, STEEL, can, gpu_lite, lines, price, register, terminal

TONES = (("#25282d", "#59d8ff"), ("#c9cdd1", "#ff4a5a"), ("#3b2b52", "#c86bff"), ("#7d1f22", "#ffb35c"), ("#c39a3a", "#7dff5a"), ("#1f3b2a", "#7dff5a"))


@model("shops")
def kevin_counter(m) -> None:
    """Comptoir en OSB et vitrine éclairée pleine de cartes « comme neuves »."""
    for x in (-1.48, 1.48):
        m.box((0.05, 1.04, 0.72), (x, 0.52, 0), "OF_planks", "#d9b98a", r=0.004)
    m.box((2.92, 0.42, 0.04), (0, 0.25, 0.32), "OF_planks", "#d9b98a", r=0.003)
    m.box((2.92, 1.0, 0.03), (0, 0.52, -0.3), "OF_satin", DARK, r=0.003)
    m.box((3.06, 0.05, 0.8), (0, 1.065, 0), "OF_oak", "#a9794a", r=0.008)
    m.box((2.92, 0.03, 0.66), (0, 0.47, 0.01), "OF_satin", "#dfe1e3", r=0.002)
    m.box((2.92, 0.012, 0.3), (0, 0.76, -0.1), "OF_glass", "#cfe6e2", r=0.0)
    m.box((2.92, 0.55, 0.008), (0, 0.75, 0.335), "OF_glass", "#dcecea", r=0.0)
    for x in (-0.98, 0.0, 0.98):
        m.box((0.02, 0.55, 0.03), (x, 0.755, 0.33), "OF_metal", STEEL, r=0.002, seg=1)
    m.box((2.9, 0.014, 0.02), (0, 1.03, 0.3), "OF_glow", "#dffcff", r=0.0)
    for k in range(6):
        tone, glow = TONES[k]
        x = -1.22 + 0.49 * k
        m.box((0.36, 0.05, 0.12), (x, 0.51, 0.14), "OF_satin", BLACK, r=0.004)
        gpu_lite(m, (x, 0.605, 0.14), (-14, 0, 0), tone, glow, 3 if k % 2 == 0 else 2)
        price(m, ("90 €", "3 €", "RIP", "VIF", "66 €", "404 €")[k], (x + 0.08, 0.512, 0.23), (-20, 0, (-1) ** k * 3), ("#ffd84a", "#ff9fb8", "#9ff07a")[k % 3])
    for k in range(9):
        with m.push((-1.25 + 0.31 * k, 0.767, -0.06), (0, 90, 0)):
            if k % 2 == 0:
                m.box((0.034, 0.006, 0.133), (0, 0.004, 0), "OF_metal", ("#33373d", "#8a2f2f", "#2f4f8a")[k % 3], r=0.001, seg=1)
                m.box((0.034, 0.006, 0.133), (0.05, 0.004, 0.01), "OF_metal", "#33373d", r=0.001, seg=1)
            else:
                m.box((0.045, 0.0035, 0.045), (0, 0.003, 0), "OF_metal", "#c3c7cc", r=0.001, seg=1)
                m.box((0.05, 0.001, 0.05), (0, 0.0012, 0), "OF_satin", "#1d4a33", r=0.0)
    # Autocollants sur l'OSB.
    m.text("GARANTI", 0.11, (-0.72, 0.31, 0.342), "OF_satin", "#f6f3ea", depth=0.0008)
    m.text("3 MINUTES", 0.11, (-0.72, 0.19, 0.342), "OF_satin", "#ff6a4a", depth=0.0008)
    for x, y, w, tone, turn, word in ((0.35, 0.3, 0.3, "#3ddc84", -5, "MINÉ AVEC AMOUR"), (0.85, 0.18, 0.26, "#ff4ad0", 6, "NI REPRIS"), (1.2, 0.34, 0.22, "#ffd84a", -9, "NI ÉCHANGÉ")):
        m.box((w, 0.075, 0.001), (x, y, 0.3415), "OF_gloss", tone, rot=(0, 0, turn), r=0.0)
        m.text(word, w * 0.115, (x, y, 0.3426), "OF_matte", "#17181a", rot=(0, 0, turn), depth=0.0003)
    register(m, (0.95, 1.09, -0.08))
    terminal(m, (0.62, 1.09, 0.2), 0)
    # Le bazar du dessus : carte ouverte, tournevis, canette, tapis.
    m.box((0.6, 0.004, 0.4), (-0.75, 1.092, 0.02), "OF_rubber", "#20507a", r=0.002, seg=1)
    gpu_lite(m, (-0.72, 1.125, 0.02), (-90, 14, 0), "#25282d", "#59d8ff", 3)
    for k, tone in enumerate(("#c23b34", "#e2b63a", "#2f7fd0")):
        m.cyl(0.009, 0.08, (-0.42 + 0.03 * k, 1.104, 0.1), "OF_gloss", tone, axis="z", seg=8)
        m.cyl(0.002, 0.08, (-0.42 + 0.03 * k, 1.104, 0.02), "OF_metal", STEEL, axis="z", seg=6, bevel=0)
    can(m, (-1.25, 1.09, 0.1), "#3ddc84")
    can(m, (-1.33, 1.09, 0.02), "#3ddc84")


@model("shops")
def kevin_gpu_wall(m) -> None:
    """Panneau perforé : le mur des cartes tombées du camion."""
    m.grounded = False
    m.box((3.4, 1.55, 0.02), (0, 1.75, 0.03), "OF_satin", "#33383e", r=0.003)
    for i in range(33):
        for j in range(15):
            m.tile(0.014, 0.014, (-1.6 + 0.1 * i, 1.05 + 0.1 * j, 0.0405), "OF_matte", "#0b0c0d")
    for y in (0.97, 2.53):
        m.box((3.46, 0.05, 0.05), (0, y, 0.035), "OF_metal", STEEL, r=0.004)
    prices = ("120 €", "45 €", "7 €", "ÇA CHAUFFE", "300 €", "2 POUR 1", "MARCHE ?", "OUI", "1 REIN", "VOLÉE*", "80 €", "DERNIÈRE")
    for k in range(12):
        x, y = -1.35 + 0.54 * (k % 6), 2.22 if k < 6 else 1.6
        tone, glow = TONES[(k * 5 + k // 6) % 6]
        for s in (-0.1, 0.1):
            m.tube([(x + s, y + 0.07, 0.04), (x + s, y + 0.066, 0.1), (x + s, y + 0.08, 0.112)], 0.003, "OF_chrome", STEEL, seg=6)
        gpu_lite(m, (x, y, 0.085), (0, 0, (-1) ** k * 1.5), tone, glow, 2 + (k * 7) % 2)
        w = 0.1 if len(prices[k]) < 6 else 0.19
        m.box((w, 0.05, 0.0015), (x + 0.04, y - 0.1, 0.075), "OF_matte", ("#ffd84a", "#ff9fb8", "#9ff07a")[k % 3], rot=(0, 0, (-1) ** k * 4), r=0.0)
        m.text(prices[k], 0.027, (x + 0.04, y - 0.1, 0.0765), "OF_matte", "#17181a", rot=(0, 0, (-1) ** k * 4), depth=0.0002)
    for x in (-1.0, 0.0, 1.0):
        m.box((0.9, 0.03, 0.05), (x, 2.62, 0.12), "OF_metal", BLACK, r=0.004)
        m.tile(0.84, 0.03, (x, 2.6035, 0.12), "OF_glow", "#eaf6ff", rot=(90, 0, 0))
    # Meuble bas : cartons de cartes.
    m.box((3.4, 0.04, 0.42), (0, 0.86, 0.22), "OF_oak", "#a9794a", r=0.005)
    m.box((3.36, 0.8, 0.38), (0, 0.44, 0.21), "OF_satin", DARK, r=0.004)
    for k in range(6):
        x = -1.4 + 0.56 * k
        m.box((0.5, 0.7, 0.02), (x, 0.46, 0.405), "OF_satin", "#3a3f46", r=0.005)
        m.box((0.16, 0.014, 0.02), (x, 0.74, 0.42), "OF_metal", STEEL, r=0.004)
        m.box((0.14, 0.05, 0.002), (x, 0.62, 0.417), "OF_matte", PAPER, r=0.0)
        m.text(("CÂBLES", "PATES", "RAM ?", "LEGUMES", "MOTHER", "PERDU")[k], 0.026, (x, 0.62, 0.4185), "OF_matte", "#1b1b1d", depth=0.0002)
    for k in range(5):
        tone, glow = TONES[k]
        x = -1.35 + 0.62 * k
        m.box((0.36, 0.2, 0.11), (x, 0.98, 0.18), "OF_gloss", shade(tone, 0.9), rot=(0, (-1) ** k * 6, 0), r=0.003, seg=1)
        with m.push((x, 0.98, 0.18), (0, (-1) ** k * 6, 0)):
            m.text(("RTX", "RX", "ARC", "VOODOO", "GTX")[k], 0.07, (-0.02, 0.02, 0.0556), "OF_satin", "#f0f0f0", depth=0.0004)
            m.tile(0.36, 0.02, (0, -0.07, 0.0556), "OF_glow", glow)


@model("shops")
def kevin_mining_rig(m) -> None:
    """Ferme de minage à la retraite, encore tiède."""
    for x in (-0.55, 0.55):
        for z in (-0.22, 0.22):
            m.box((0.03, 1.3, 0.03), (x, 0.72, z), "OF_metal", STEEL, r=0.002, seg=1)
            m.cyl(0.03, 0.02, (x, 0.03, z), "OF_rubber", BLACK, axis="x", seg=14)
    for y in (0.12, 0.62, 1.08, 1.36):
        for z in (-0.22, 0.22):
            m.box((1.1, 0.03, 0.03), (0, y, z), "OF_metal", STEEL, r=0.002, seg=1)
        for x in (-0.55, 0.55):
            m.box((0.03, 0.03, 0.42), (x, y, 0), "OF_metal", STEEL, r=0.002, seg=1)
    m.box((1.08, 0.012, 0.42), (0, 0.14, 0), "OF_satin", DARK, r=0.0)
    for row, y in enumerate((0.71, 1.17)):
        for k in range(6):
            tone, glow = TONES[(k + row * 2) % 6]
            with m.push((-0.43 + 0.172 * k, y, 0.0), (0, 90, 0)):
                gpu_lite(m, (0, 0, 0), (0, 0, 0), tone, glow, 3)
            m.tube([(-0.43 + 0.172 * k, y + 0.06, -0.06), (-0.41 + 0.172 * k, y + 0.13, -0.1), (-0.4 + 0.172 * k, y - 0.1, -0.2), (-0.2 + 0.08 * k, 0.32, -0.1)], 0.006, "OF_rubber", ("#1a1b1e", "#c23b34", "#e2b63a")[k % 3], seg=6, smooth=5)
    for x in (-0.36, -0.16):
        with m.push((x, 0.15, 0.05)):
            m.box((0.15, 0.086, 0.14), (0, 0.045, 0), "OF_satin", BLACK, r=0.003)
            m.vents(0.11, 0.06, (0, 0.045, 0.071), 6)
    m.box((0.32, 0.004, 0.3), (0.25, 0.17, 0), "OF_gloss", "#12301f", r=0.0)
    m.box((0.05, 0.04, 0.05), (0.22, 0.19, 0), "OF_metal", STEEL, r=0.002)
    m.box((0.2, 0.1, 0.02), (0.25, 0.25, 0.2), "OF_satin", BLACK, r=0.004)
    m.text("1337 °C", 0.036, (0.25, 0.25, 0.211), "OF_glow", "#ff5a3a", depth=0.0004)
    m.box((0.62, 0.2, 0.012), (0, 1.49, 0.21), "OF_cardboard", "#c4a27a", rot=(-6, 0, -2), r=0.0)
    m.text("A MINÉ 3 JOURS", 0.05, (0, 1.52, 0.2185), "OF_matte", "#1b1b1d", rot=(-6, 0, -2), depth=0.0003)
    m.text("(TERRESTRES ?)", 0.036, (0, 1.455, 0.222), "OF_matte", "#c23b34", rot=(-6, 0, -2), depth=0.0003)


@model("shops")
def kevin_bench(m) -> None:
    """Établi de réparation : PC ouvert, fer à souder, écran, outils au mur."""
    for x in (-0.86, 0.86):
        for z in (-0.3, 0.3):
            m.box((0.05, 0.86, 0.05), (x, 0.43, z), "OF_metal", "#3f6b4a", r=0.003, seg=1)
        m.box((0.04, 0.05, 0.6), (x, 0.2, 0), "OF_metal", "#3f6b4a", r=0.003, seg=1)
    m.box((1.76, 0.02, 0.56), (0, 0.23, 0), "OF_planks", "#b89468", r=0.002)
    m.box((1.86, 0.06, 0.72), (0, 0.89, 0), "OF_oak", "#a9794a", r=0.006)
    m.box((1.86, 0.95, 0.02), (0, 1.42, -0.34), "OF_satin", "#40464d", r=0.003)
    for i in range(18):
        for j in range(8):
            m.tile(0.012, 0.012, (-0.85 + 0.1 * i, 1.07 + 0.1 * j, -0.3295), "OF_matte", "#0b0c0d")
    m.box((0.7, 0.004, 0.5), (0.1, 0.922, 0.05), "OF_rubber", "#20507a", r=0.002, seg=1)
    with m.push((0.12, 0.925, 0.02), (0, 108, 0)):
        pc.case_frame(m)
        with m.push((0.079, 0.29, -0.1), (90, 0, 90)):
            pc.motherboard(m)
    # Outils accrochés.
    for k in range(6):
        x = -0.78 + 0.085 * k
        m.cyl(0.011, 0.1, (x, 1.62, -0.31), "OF_gloss", ("#c23b34", "#e2b63a", "#2f7fd0")[k % 3], seg=8)
        m.cyl(0.003, 0.1, (x, 1.52, -0.31), "OF_metal", STEEL, seg=6, bevel=0)
    for k in range(4):
        m.torus(0.055 + 0.006 * k, 0.006, (0.5 + 0.02 * k, 1.68, -0.3 + 0.012 * k), "OF_rubber", ("#2a66b0", "#1a1b1e", "#c9812c", "#1a1b1e")[k], axis="z", seg=20, ring=6)
    m.box((0.3, 0.2, 0.002), (0.72, 1.35, -0.328), "OF_matte", PAPER, r=0.0)
    m.text("ÇA MARCHAIT", 0.034, (0.72, 1.39, -0.326), "OF_matte", "#1b1b1d", depth=0.0002)
    m.text("CHEZ MOI", 0.034, (0.72, 1.34, -0.326), "OF_matte", "#c23b34", depth=0.0002)
    # Écran d'oscilloscope, station de soudage, lampe loupe.
    m.box((0.36, 0.24, 0.2), (-0.62, 1.04, -0.18), "OF_satin", "#c3bfae", r=0.01)
    m.tile(0.2, 0.16, (-0.68, 1.05, -0.0785), "OF_glow", "#0c2a18")
    pts = [(-0.77 + 0.018 * k, 1.05 + 0.05 * math.sin(k * 1.15), -0.077) for k in range(11)]
    m.tube(pts, 0.002, "OF_glow", "#6bffa8", seg=4, smooth=3)
    for k in range(6):
        m.cyl(0.013, 0.012, (-0.535 + 0.04 * (k % 2), 1.12 - 0.05 * (k // 2), -0.074), "OF_satin", BLACK, axis="z", seg=12)
    m.box((0.14, 0.1, 0.14), (-0.3, 0.97, -0.2), "OF_satin", "#2f5f9a", r=0.008)
    m.text("420", 0.034, (-0.3, 0.985, -0.129), "OF_glow", "#ff5a3a", depth=0.0003)
    m.tube([(-0.26, 0.95, -0.13), (-0.2, 0.93, 0.02), (-0.28, 0.93, 0.16)], 0.004, "OF_rubber", BLACK, seg=6, smooth=5)
    m.cyl(0.009, 0.13, (-0.34, 0.935, 0.2), "OF_satin", "#2f7fd0", axis="x", seg=10)
    m.cyl(0.003, 0.06, (-0.435, 0.935, 0.2), "OF_metal", STEEL, axis="x", seg=6)
    m.tube([(0.8, 0.92, -0.25), (0.82, 1.35, -0.2), (0.45, 1.62, 0.02)], 0.009, "OF_metal", STEEL, seg=8)
    m.torus(0.075, 0.012, (0.4, 1.6, 0.05), "OF_satin", PAPER, rot=(20, 0, 10), seg=24, ring=8)
    m.torus(0.06, 0.004, (0.4, 1.594, 0.05), "OF_glow", "#ffffff", rot=(20, 0, 10), seg=24, ring=6)
    for k in range(3):
        m.box((0.24, 0.16, 0.3), (-0.55 + 0.4 * k, 0.32, 0.05), "OF_satin", ("#c23b34", "#2f7fd0", "#e2b63a")[k], r=0.012, taper=1.12)


@model("shops")
def kevin_bargain_bins(m) -> None:
    """Bacs à fouiller : la RAM au kilo, les câbles VGA en vrac."""
    m.box((1.7, 0.05, 0.8), (0, 0.5, 0), "OF_planks", "#c9a878", r=0.004)
    for x in (-0.75, 0.75):
        m.extrude([(-0.35, 0.0), (-0.29, 0.0), (0.02, 0.48), (0.29, 0.0), (0.35, 0.0), (0.06, 0.5), (-0.06, 0.5)][::1], 0.05, (x, 0, 0), "OF_planks", "#a98860", r=0.0, rot=(0, 90, 0))
    for k in range(3):
        x = -0.56 + 0.56 * k
        tone = ("#c23b34", "#2f7fd0", "#e2b63a")[k]
        for s in (-1, 1):
            m.box((0.5, 0.2, 0.014), (x, 0.62, s * 0.33), "OF_satin", tone, r=0.004, seg=1)
            m.box((0.014, 0.2, 0.66), (x + s * 0.245, 0.62, 0), "OF_satin", tone, r=0.004, seg=1)
        m.box((0.48, 0.02, 0.64), (x, 0.65, 0), "OF_matte", "#141517", r=0.0)
        price(m, ("1 €/KG", "GRATUIT", "SURPRISE")[k], (x, 0.6, 0.345), (0, 0, (-1) ** k * 3), "#f6f3ea", 0.11)
    for k in range(26):
        m.box((0.034, 0.133, 0.007), (-0.56 + m.random.uniform(-0.18, 0.18), 0.68 + m.random.uniform(0, 0.03), m.random.uniform(-0.25, 0.25)), "OF_metal",
              ("#33373d", "#8a2f2f", "#2f4f8a", "#1f5a3a")[k % 4], rot=(m.random.uniform(50, 110), m.random.uniform(0, 180), 0), r=0.0)
    for k in range(11):
        c = [(m.random.uniform(-0.18, 0.18), 0.68 + m.random.uniform(0, 0.07), m.random.uniform(-0.26, 0.26)) for _ in range(6)]
        m.tube(c, 0.006, "OF_rubber", ("#1a1b1e", "#2a4a8a", "#d8d4c8")[k % 3], seg=5, smooth=4)
        m.box((0.045, 0.018, 0.035), c[0], "OF_satin", "#2a4a8a", rot=(0, 40 * k, 0), r=0.003, seg=1)
    for k in range(9):
        m.box((0.13, 0.13, 0.026), (0.56 + m.random.uniform(-0.12, 0.12), 0.69 + 0.012 * k, m.random.uniform(-0.2, 0.2)), "OF_satin", ("#1a1b1e", "#8a6a4a", "#c9cdd1")[k % 3], rot=(80 + m.random.uniform(-20, 20), 40 * k, 0), r=0.004, seg=1)
        m.cyl(0.05, 0.028, (0.56 + m.random.uniform(-0.12, 0.12), 0.72 + 0.01 * k, m.random.uniform(-0.2, 0.2)), "OF_matte", "#101113", rot=(20 * k % 60, 0, 10), seg=16, bevel=0)


@model("shops")
def kevin_neon(m) -> None:
    """Néon mural : une puce qui clignote de l'œil."""
    m.grounded = False
    green, blue = "#5dff9a", "#59d8ff"
    m.box((1.5, 0.95, 0.02), (0, 0.48, 0.015), "OF_glass_dark", "#20262b", r=0.004)
    m.tube([(-0.32, 0.2, 0.05), (0.32, 0.2, 0.05), (0.32, 0.76, 0.05), (-0.32, 0.76, 0.05)], 0.012, "OF_glow", green, seg=8, closed=True)
    for k in range(4):
        for s in (-1, 1):
            x = -0.21 + 0.14 * k
            m.tube([(x, 0.48 + s * 0.31, 0.05), (x, 0.48 + s * 0.4, 0.05)], 0.009, "OF_glow", green, seg=6)
            m.tube([(s * 0.35, 0.27 + 0.14 * k, 0.05), (s * 0.44, 0.27 + 0.14 * k, 0.05)], 0.009, "OF_glow", green, seg=6)
    m.tube([(-0.16, 0.56, 0.05), (-0.16, 0.63, 0.05)], 0.012, "OF_glow", blue, seg=8)
    m.tube([(0.1, 0.6, 0.05), (0.16, 0.62, 0.05), (0.22, 0.6, 0.05)], 0.012, "OF_glow", blue, seg=8, smooth=4)
    m.tube([(-0.17, 0.42, 0.05), (-0.08, 0.34, 0.05), (0.08, 0.34, 0.05), (0.17, 0.42, 0.05)], 0.012, "OF_glow", blue, seg=8, smooth=5)
    m.text("ON", 0.16, (-0.59, 0.48, 0.04), "OF_glow", "#ff5d8f", depth=0.004)
    m.text("OFF", 0.13, (0.59, 0.48, 0.04), "OF_satin", "#4a4e54", depth=0.004)


@model("shops")
def kevin_window(m) -> None:
    """Étalage de vitrine : pyramide de cartes et vieille tour ouverte."""
    for k, (w, h) in enumerate(((2.2, 0.3), (1.6, 0.6), (0.9, 0.9))):
        m.box((w, h, 0.62 - 0.17 * k), (0, h / 2, -0.09 * k - 0.0), "OF_satin", ("#1d1f22", "#24272b", "#2b2f34")[k], r=0.004)
        m.box((w - 0.02, 0.008, 0.008), (0, h - 0.02, 0.315 - 0.175 * k), "OF_glow", "#5dff9a", r=0.0)
    spots = ((-0.95, 0.38, 0.22), (0.95, 0.38, 0.22), (-0.62, 0.68, 0.06), (0.62, 0.68, 0.06), (0.0, 0.99, -0.1), (0.0, 0.38, 0.25))
    for k, (x, y, z) in enumerate(spots):
        tone, glow = TONES[(k * 2 + 1) % 6]
        gpu_lite(m, (x, y, z), (-10, -12 * x, 0), tone, glow, 3)
        price(m, ("999 €", "?? €", "NON", "12 €", "PAS À VENDRE", "OCCAZ")[k] if k != 4 else "MA PREMIÈRE", (x + 0.05, y - 0.075, z + 0.05), (-25, -12 * x, 0), "#ffd84a", 0.045 if k != 4 else 0.07)
