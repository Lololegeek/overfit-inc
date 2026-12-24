"""Kebab du Prompt : vitrine à crudités, broches, menus lumineux, banquettes."""

from __future__ import annotations

import math

from kit import Vector, noise, shade
from registry import model
from shop_kit import BLACK, DARK, INOX, PAPER, STEEL, bottle, can, lightbox, lines, register, terminal

RED = "#a8261f"
CREAM = "#efe6cf"
MEAT = ("#7a3d1c", "#9a5428", "#6b3016", "#a8622f", "#84431f")


def meat(m, at, r: float = 0.13, h: float = 0.72) -> None:
    """Broche de viande dorée, tranches irrégulières."""
    def slices(a, y):
        return 1 + 0.07 * noise.noise(Vector((math.cos(a) * 2, y * 45, math.sin(a) * 2))) + 0.03 * noise.noise(Vector((math.cos(a) * 5, y * 16, math.sin(a) * 5)))
    count = 10
    step = h / count
    for k in range(count):
        y, rk = step * k, r * (0.7 + 0.05 * k)
        m.lathe([(rk * 0.8, y), (rk * 1.02, y + step * 0.2), (rk * 1.05, y + step * 0.5), (rk * 1.02, y + step * 0.85), (rk * 0.8, y + step * 1.05)], at, "OF_satin", MEAT[k % 5], seg=24, wave=slices, sharp=60)
    m.lathe([(r * 1.1, h), (r * 0.9, h + 0.03), (0, h + 0.05)], at, "OF_satin", "#8a4a26", seg=20, wave=slices)
    m.cyl(0.008, h + 0.22, (at[0], at[1] + h / 2, at[2]), "OF_chrome", INOX, seg=8, bevel=0)
    m.ball((0.08, 0.06, 0.08), (at[0], at[1] + h + 0.075, at[2]), "OF_satin", "#c23b2c", seg=14)


def tray(m, x: float, z: float, tone: str, kind: int, w: float = 0.32, d: float = 0.36) -> None:
    """Bac gastro rempli : crudités hachées en petits morceaux."""
    for s in (-1, 1):
        m.box((w, 0.05, 0.008), (x, 0.945, z + s * d / 2), "OF_metal", INOX, r=0.0)
        m.box((0.008, 0.05, d), (x + s * w / 2, 0.945, z), "OF_metal", INOX, r=0.0)
    m.grid(w - 0.01, d - 0.01, lambda u, v: 0.02 * (1 - u * u) * (1 - v * v) + 0.008 * noise.noise(Vector((u * 5, v * 5, x * 9))), (x, 0.94, z), "OF_satin", shade(tone, 0.75), n=8)
    for k in range(26):
        px, pz = m.random.uniform(-w * 0.42, w * 0.42), m.random.uniform(-d * 0.42, d * 0.42)
        y = 0.956 + 0.018 * (1 - (px / w * 2) ** 2)
        c = shade(tone, m.random.uniform(0.85, 1.2))
        turn = (m.random.uniform(-25, 25), m.random.uniform(0, 180), m.random.uniform(-25, 25))
        if kind == 0:  # rondelles
            m.cyl(0.026, 0.007, (x + px, y, z + pz), "OF_gloss", c, seg=10, bevel=0, rot=turn)
        elif kind == 1:  # anneaux d'oignon
            m.torus(0.022, 0.004, (x + px, y, z + pz), "OF_gloss", c, seg=10, ring=4, rot=turn)
        else:  # lanières
            m.box((0.07, 0.006, 0.013), (x + px, y, z + pz), "OF_satin", c, rot=turn, r=0.0)


@model("shops")
def kebab_counter(m) -> None:
    """Comptoir inox, façade carrelée, vitrine pare-haleine et ses crudités."""
    m.box((3.2, 0.86, 0.62), (0, 0.45, -0.02), "OF_metal", INOX, r=0.006)
    for i in range(16):
        for j in range(5):
            tone = RED if (i + j) % 2 == 0 else CREAM
            m.box((0.192, 0.142, 0.012), (-1.5 + 0.2 * i, 0.2 + 0.15 * j, 0.3), "OF_gloss", tone, r=0.003, seg=1)
    m.box((3.24, 0.08, 0.6), (0, 0.04, -0.03), "OF_matte", BLACK, r=0.0)
    m.box((3.26, 0.035, 0.74), (0, 0.9, 0), "OF_metal", INOX, r=0.008)
    for k, (tone, kind) in enumerate((("#c8372a", 0), ("#e9dfe6", 1), ("#6f9a3c", 2), ("#b0803f", 2), ("#d9852f", 2))):
        tray(m, -1.38 + 0.345 * k, 0.05, tone, kind)
    # Vitre bombée et sa tablette, au-dessus des bacs seulement.
    m.side([(0.36, 0.92), (0.33, 1.16), (0.24, 1.3), (0.23, 1.3), (0.32, 1.155), (0.35, 0.92)], 1.78, (-0.69, 0, 0), mat="OF_glass", color="#dcecea", r=0.0)
    m.box((1.8, 0.012, 0.32), (-0.69, 1.306, 0.08), "OF_glass", "#dcecea", r=0.0)
    for x in (-1.58, 0.2):
        m.tube([(x, 0.91, 0.34), (x, 1.15, 0.31), (x, 1.3, 0.22), (x, 1.3, -0.08), (x, 0.92, -0.1)], 0.01, "OF_chrome", STEEL, seg=8)
    m.box((1.76, 0.02, 0.03), (-0.69, 1.29, 0.18), "OF_glow", "#fff1d0", r=0.0)
    for k, (tone, cap) in enumerate((("#f4f0e4", "#c23b34"), ("#c8372a", "#2a2c30"), ("#e2b63a", "#e2b63a"), ("#d9692a", "#3f8f52"), ("#7b4fd0", "#7b4fd0"))):
        bottle(m, (-1.4 + 0.1 * k, 1.313, 0.06), tone, cap, 0.21, 0.031)
    m.text("SAUCE : BLANCHE · HARISSA · GPU", 0.042, (-0.69, 1.1, 0.352), "OF_satin", "#a8261f", rot=(-8, 0, 0), depth=0.0003)
    # Coin caisse : caisse, terminal, planche à découper, pot de piments.
    register(m, (1.2, 0.918, -0.08), 0, DARK, "#c9692a")
    terminal(m, (0.86, 0.918, 0.2))
    m.box((0.4, 0.025, 0.28), (0.5, 0.93, -0.12), "OF_oak", "#c79a68", r=0.006)
    m.box((0.26, 0.05, 0.03), (0.5, 0.965, -0.1), "OF_metal", STEEL, rot=(0, 24, 0), r=0.002)
    m.lathe([(0.0, 0), (0.05, 0), (0.055, 0.03), (0.05, 0.12), (0.045, 0.12), (0.05, 0.03), (0, 0.01)], (0.52, 0.918, 0.22), "OF_gloss", "#dfe1e3", seg=16)
    for k in range(7):
        m.ball((0.018, 0.018, 0.05), (0.52 + 0.022 * math.cos(k * 0.9), 1.035, 0.22 + 0.022 * math.sin(k * 0.9)), "OF_gloss", "#7da03c", rot=(20 * k, 50 * k, 0), seg=8)
    m.text("KEBAB DU PROMPT", 0.15, (0, 0.5, 0.309), "OF_satin", "#ffd23f", depth=0.004)


@model("shops")
def kebab_backline(m) -> None:
    """Ligne de cuisson : deux broches, friteuse, plancha et hotte."""
    m.box((3.4, 0.84, 0.66), (0, 0.44, 0.35), "OF_metal", INOX, r=0.006)
    for k in range(5):
        x = -1.36 + 0.68 * k
        m.box((0.64, 0.66, 0.02), (x, 0.46, 0.685), "OF_metal", shade(INOX, 1.06), r=0.006)
        m.tube([(x - 0.2, 0.72, 0.69), (x - 0.2, 0.72, 0.72), (x + 0.2, 0.72, 0.72), (x + 0.2, 0.72, 0.69)], 0.008, "OF_chrome", STEEL, seg=8)
    m.box((3.44, 0.035, 0.72), (0, 0.88, 0.36), "OF_metal", INOX, r=0.008)
    m.box((3.44, 1.0, 0.02), (0, 1.38, 0.012), "OF_metal", shade(INOX, 0.95), r=0.0)
    for x in (-1.2, -0.6):
        m.box((0.46, 0.9, 0.07), (x, 1.35, 0.08), "OF_metal", STEEL, r=0.01)
        for k in range(4):
            m.box((0.36, 0.15, 0.01), (x, 1.05 + 0.19 * k, 0.118), "OF_glow", "#8a2c0c", r=0.0)
            for j in range(5):
                m.box((0.34, 0.009, 0.006), (x, 0.995 + 0.19 * k + 0.028 * j, 0.125), "OF_glow", "#ff7a2a", r=0.0)
        m.lathe([(0.0, 0), (0.19, 0), (0.2, 0.03), (0.19, 0.03), (0.18, 0.01), (0, 0.01)], (x, 0.9, 0.34), "OF_chrome", STEEL, seg=28)
        meat(m, (x, 0.96, 0.34), 0.13 if x < -1 else 0.105)
    # Plancha et friteuse.
    m.box((0.62, 0.06, 0.52), (0.18, 0.925, 0.36), "OF_metal", "#3b3f44", r=0.006)
    for k in range(4):
        m.lathe([(0, 0), (0.07, 0.0), (0.075, 0.012), (0.06, 0.024), (0, 0.028)], (0.02 + 0.14 * (k % 2) * 2, 0.956, 0.26 + 0.2 * (k // 2)), "OF_matte", "#d8b27a", seg=14)
    for s in (0, 1):
        x = 0.82 + 0.34 * s
        m.box((0.32, 0.12, 0.5), (x, 0.95, 0.36), "OF_metal", INOX, r=0.008)
        m.box((0.26, 0.004, 0.4), (x, 1.0112, 0.36), "OF_gloss", "#c08a2c", r=0.0)
        for i in range(7):
            m.box((0.004, 0.12, 0.3), (x - 0.11 + 0.037 * i, 1.1, 0.34), "OF_metal", STEEL, r=0.0)
        for i in range(8):
            m.box((0.23, 0.004, 0.004), (x, 1.05 + 0.05 * (i % 3), 0.19 + 0.3 * (i // 4)), "OF_metal", STEEL, r=0.0)
        m.tube([(x, 1.16, 0.49), (x, 1.2, 0.62), (x, 1.2, 0.74)], 0.009, "OF_satin", BLACK, seg=8)
        for k in range(24):
            m.box((0.011, 0.011, 0.09), (x + m.random.uniform(-0.09, 0.09), 1.07 + m.random.uniform(0, 0.07), 0.34 + m.random.uniform(-0.12, 0.12)), "OF_satin", "#e8b84a", rot=(m.random.uniform(-50, 50), m.random.uniform(0, 180), 0), r=0.0)
    m.box((0.28, 0.32, 0.4), (1.5, 1.06, 0.3), "OF_metal", STEEL, r=0.01)
    m.tile(0.2, 0.2, (1.5, 1.08, 0.501), "OF_glow", "#3a1a08")
    # Hotte et son conduit.
    m.side([(0.0, 0.0), (0.78, 0.0), (0.78, 0.1), (0.3, 0.42), (0.0, 0.42)], 3.4, (0, 2.12, 0.0), mat="OF_metal", color=INOX, r=0.006)
    m.vents(3.2, 0.6, (0, 2.118, 0.38), 6, rot=(90, 0, 0))
    m.box((3.0, 0.012, 0.03), (0, 2.114, 0.66), "OF_glow", "#fff1d0", r=0.0)
    m.cyl(0.17, 0.42, (0.9, 2.74, 0.2), "OF_metal", STEEL, seg=24)
    m.torus(0.172, 0.01, (0.9, 2.6, 0.2), "OF_metal", STEEL, seg=24, ring=6)
    m.text("NE PAS TOUCHER : 200 °C (ET LE PATRON)", 0.05, (0, 2.17, 0.783), "OF_satin", "#a8261f", depth=0.0005)
    for k in range(4):
        m.tube([(0.1 + 0.1 * k, 1.78, 0.03), (0.1 + 0.1 * k, 1.5, 0.05)], 0.006, "OF_chrome", STEEL, seg=6)
        m.ball((0.07, 0.03, 0.05) if k % 2 else (0.05, 0.09, 0.01), (0.1 + 0.1 * k, 1.47, 0.05), "OF_chrome", STEEL, seg=12)
    m.box((0.5, 0.02, 0.03), (0.25, 1.79, 0.03), "OF_chrome", STEEL, r=0.004)


@model("shops")
def kebab_menu(m) -> None:
    """Trois menus lumineux suspendus au-dessus du comptoir (base = bas du panneau)."""
    m.grounded = False
    dishes = ((("LES CLASSIQUES", "#ffd23f"), ("Le Prompt simple", "6,50"), ("Le Few-Shot (x3)", "8,00"), ("Le Zero-Shot (vide)", "4,00"), ("Le Fine-Tuné maison", "9,50"), ("Token en supplément", "0,50")),
              (("LES GROS MODÈLES", "#ff9f43"), ("Menu 7B", "9,00"), ("Menu 70B", "14,00"), ("Menu 405B (livré en camion)", "99,00"), ("Contexte long 1 m", "18,00"), ("Quantifié (sans viande)", "7,00")),
              (("ACCOMPAGNEMENTS", "#7dff9a"), ("Frites sur-apprises", "3,50"), ("Salade d'embeddings", "4,50"), ("Sauce GPU (très chaude)", "1,00"), ("Ayran « Cold Start »", "2,00"), ("Hallucination du jour", "??")))
    for k, dish in enumerate(dishes):
        x = -1.12 + 1.12 * k
        m.box((1.08, 0.64, 0.07), (x, 0.32, 0), "OF_metal", BLACK, r=0.006)
        m.tile(1.02, 0.58, (x, 0.32, 0.0365), "OF_glow", "#2a1712")
        m.text(dish[0][0], 0.062, (x, 0.555, 0.038), "OF_glow", dish[0][1], depth=0.0003)
        for j, (name, cost) in enumerate(dish[1:]):
            y = 0.46 - 0.078 * j
            m.text(name, 0.034, (x - 0.12, y, 0.038), "OF_glow", "#fff4dc", depth=0.0002)
            m.text(cost, 0.038, (x + 0.42, y, 0.038), "OF_glow", dish[0][1], depth=0.0002)
        for s in (-0.45, 0.45):
            m.cyl(0.005, 0.3, (x + s, 0.79, 0), "OF_metal", STEEL, seg=6, bevel=0)


@model("shops")
def drinks_fridge(m) -> None:
    """Frigo à porte vitrée : canettes alignées et bandeau lumineux."""
    m.box((0.72, 1.96, 0.04), (0, 1.0, -0.3), "OF_satin", BLACK, r=0.004)
    for x in (-0.345, 0.345):
        m.box((0.03, 1.96, 0.62), (x, 1.0, 0), "OF_satin", BLACK, r=0.004)
    m.box((0.72, 0.2, 0.62), (0, 0.11, 0), "OF_satin", BLACK, r=0.004)
    m.vents(0.6, 0.12, (0, 0.12, 0.31), 6)
    m.box((0.72, 0.26, 0.64), (0, 1.87, 0.01), "OF_satin", BLACK, r=0.006)
    m.tile(0.68, 0.2, (0, 1.87, 0.3312), "OF_glow", "#c23b34")
    m.text("COLD START", 0.1, (0, 1.87, 0.333), "OF_glow", "#ffffff", depth=0.0006)
    m.tile(0.66, 1.5, (0, 0.98, -0.278), "OF_satin", "#dfe6ea")
    for s in (-1, 1):
        m.box((0.012, 1.48, 0.012), (s * 0.32, 0.98, 0.24), "OF_glow", "#eaf6ff", r=0.0)
    tones = ("#c23b34", "#2f7fd0", "#3f8f52", "#e2a63a", "#7b4fd0", "#d8dadc")
    for j in range(5):
        y = 0.235 + 0.292 * j
        m.box((0.66, 0.01, 0.5), (0, y, 0), "OF_metal", STEEL, r=0.0)
        for i in range(8):
            tone = tones[(j * 2 + i // 3) % 6]
            if j in (1, 3):
                for z in (0.18, 0.09):
                    can(m, (-0.28 + 0.08 * i, y + 0.005, z), tone)
            else:
                bottle(m, (-0.28 + 0.08 * i, y + 0.005, 0.17), tone, "#f0f0f0", 0.235, 0.032)
        m.tile(0.64, 0.03, (0, y - 0.004, 0.252), "OF_matte", "#ffd84a")
    m.box((0.66, 1.52, 0.012), (0, 0.98, 0.312), "OF_glass", "#dcecea", r=0.0)
    for x in (-0.33, 0.33):
        m.box((0.03, 1.54, 0.03), (x, 0.98, 0.315), "OF_satin", DARK, r=0.004)
    m.tube([(0.31, 0.75, 0.33), (0.31, 0.77, 0.37), (0.31, 1.2, 0.37), (0.31, 1.22, 0.33)], 0.011, "OF_chrome", STEEL, seg=8)


@model("shops")
def kebab_booth(m) -> None:
    """Table et deux banquettes de skaï rouge, plateau entamé."""
    for s in (-1, 1):
        with m.push((s * 0.78, 0, 0), (0, -90 * s, 0)):
            m.box((1.2, 0.3, 0.46), (0, 0.17, 0), "OF_satin", BLACK, r=0.006)
            m.cushion((1.2, 0.17, 0.52), (0, 0.4, 0.03), "OF_leather", RED, puff=0.25, n=9)
            m.box((1.2, 0.95, 0.06), (0, 0.5, -0.25), "OF_satin", BLACK, r=0.01)
            for k in range(4):
                m.cushion((0.31, 0.5, 0.13), (-0.45 + 0.3 * k, 0.74, -0.185), "OF_leather", RED, puff=0.4, n=7)
            m.box((1.22, 0.03, 0.1), (0, 0.985, -0.235), "OF_chrome", STEEL, r=0.008)
    m.box((0.66, 0.035, 1.1), (0, 0.745, 0), "OF_gloss", CREAM, r=0.008, seg=3)
    m.box((0.67, 0.022, 1.11), (0, 0.745, 0), "OF_chrome", STEEL, r=0.008)
    m.cyl(0.035, 0.7, (0, 0.38, 0), "OF_chrome", STEEL, seg=18)
    m.cyl(0.22, 0.025, (0, 0.013, 0), "OF_metal", BLACK, seg=28)
    # Plateau, kebab mordu, frites, canette, distributeur de serviettes.
    m.box((0.4, 0.012, 0.3), (0.05, 0.77, 0.25), "OF_satin", "#8a5a3a", r=0.005, rot=(0, 82, 0))
    m.side([(-0.09, 0), (0.09, 0), (0.1, 0.035), (0.05, 0.075), (-0.05, 0.075), (-0.1, 0.035)], 0.09, (0.02, 0.777, 0.3), mat="OF_matte", color="#d8a868", r=0.012)
    for k in range(9):
        m.box((0.05, 0.012, 0.02), (0.065, 0.8 + 0.006 * (k % 4), 0.24 + 0.015 * k), "OF_satin", (MEAT[k % 5], "#6f9a3c", "#c8372a")[k % 3], rot=(20 * k, 30 * k, 0), r=0.0)
    m.box((0.1, 0.05, 0.08), (0.06, 0.8, 0.13), "OF_cardboard", "#c23b34", r=0.0, taper=1.2)
    for k in range(16):
        m.box((0.008, 0.075, 0.008), (0.06 + m.random.uniform(-0.04, 0.04), 0.84, 0.13 + m.random.uniform(-0.03, 0.03)), "OF_satin", "#e8b84a", rot=(m.random.uniform(-20, 20), 0, m.random.uniform(-20, 20)), r=0.0)
    can(m, (-0.18, 0.765, 0.2), "#2f7fd0")
    m.box((0.11, 0.13, 0.09), (0, 0.83, -0.4), "OF_chrome", STEEL, r=0.006)
    m.box((0.075, 0.03, 0.06), (0, 0.9, -0.4), "OF_matte", PAPER, r=0.003)
    bottle(m, (-0.12, 0.764, -0.38), "#c8372a", "#c8372a", 0.19, 0.026)
    bottle(m, (0.13, 0.764, -0.37), "#f4f0e4", "#e2b63a", 0.19, 0.026)


@model("shops")
def kebab_neon(m) -> None:
    """Néon : une broche qui fume et « OUVERT (JUSQU'AU BUG) »."""
    m.grounded = False
    m.box((1.7, 0.9, 0.02), (0, 0.45, 0.015), "OF_glass_dark", "#20262b", r=0.004)
    orange, red = "#ffb03a", "#ff4a3a"
    m.tube([(-0.6, 0.15, 0.05), (-0.6, 0.78, 0.05)], 0.009, "OF_glow", "#fff1d0", seg=6)
    for k in range(5):
        r = 0.1 + 0.022 * k
        m.tube([(-0.6 - r, 0.25 + 0.09 * k, 0.05), (-0.6 + r, 0.25 + 0.09 * k, 0.05), (-0.6 + r + 0.012, 0.31 + 0.09 * k, 0.05), (-0.6 - r - 0.012, 0.31 + 0.09 * k, 0.05)], 0.009, "OF_glow", orange, seg=6, closed=True)
    m.text("OUVERT", 0.27, (0.22, 0.55, 0.045), "OF_glow", red, depth=0.004)
    m.text("(JUSQU'AU BUG)", 0.1, (0.22, 0.28, 0.045), "OF_glow", orange, depth=0.003)
    m.tube([(-0.3, 0.14, 0.05), (0.72, 0.14, 0.05)], 0.009, "OF_glow", "#59d8ff", seg=6)


@model("shops")
def kebab_window(m) -> None:
    """Étalage : géant kebab en résine et pancarte."""
    m.box((1.5, 0.35, 0.6), (0, 0.175, 0), "OF_gloss", RED, r=0.008)
    m.box((1.52, 0.03, 0.62), (0, 0.355, 0), "OF_chrome", STEEL, r=0.006)

    def bun(p):
        p.y *= 1 if p.y > 0 else 0.6
        return p
    for s in (-1, 1):
        m.ball((1.1, 0.5, 0.42), (0, 0.62, s * 0.09 - 0.02), "OF_satin", "#c98a45", seg=36, deform=bun, rot=(s * 16, 0, 0))
    for k in range(34):
        x = -0.46 + 0.028 * k
        y = 0.72 + 0.1 * math.sqrt(max(0.0, 1 - (x / 0.52) ** 2))
        tone, size = ((MEAT[k % 5], (0.13, 0.03, 0.1)), ("#7da03c", (0.12, 0.012, 0.16)), ("#c8372a", (0.1, 0.02, 0.1)), ("#efe6ee", (0.09, 0.012, 0.12)))[k % 4]
        m.box(size, (x, y + 0.03 * (k % 3), 0.0), "OF_gloss", tone, rot=(20 * (k % 5) - 40, 40 * k, 15 * (k % 3) - 15), r=0.004, seg=1)
    m.box((0.5, 0.34, 0.012), (0.92, 0.6, 0.12), "OF_matte", BLACK, rot=(-10, -14, 0), r=0.003)
    with m.push((0.92, 0.6, 0.12), (-10, -14, 0)):
        m.text("SI TU LIS ÇA", 0.056, (0, 0.09, 0.0065), "OF_matte", "#ffd23f", depth=0.0002)
        m.text("TU AS FAIM", 0.056, (0, 0.02, 0.0065), "OF_matte", "#ffffff", depth=0.0002)
        m.text("(97 % de confiance)", 0.034, (0, -0.07, 0.0065), "OF_matte", "#c9ccd0", depth=0.0002)
    m.cyl(0.012, 0.42, (0.92, 0.2, 0.09), "OF_metal", STEEL, seg=8)
    m.cyl(0.13, 0.014, (0.92, 0.008, 0.09), "OF_metal", BLACK, seg=24)
