"""Alibubba Point Relais : montagnes de colis, consignes, convoyeur."""

from __future__ import annotations

import math

from kit import shade
from registry import model
from shop_kit import BLACK, DARK, INOX, PAPER, STEEL, lightbox, parcel, price, register, terminal

ORANGE = "#ff7a1a"
TONES = ("#c4a27a", "#b8946a", "#d0b08a", "#c9a67c", "#ad8a60")


@model("shops")
def parcel_counter(m) -> None:
    """Comptoir orange, balance, douchette, scotch et rouleau de bulles."""
    m.box((3.1, 0.96, 0.6), (0, 0.5, -0.03), "OF_satin", "#e9e7e0", r=0.008)
    m.box((3.12, 0.3, 0.012), (0, 0.78, 0.278), "OF_gloss", ORANGE, r=0.002)
    m.box((3.12, 0.1, 0.62), (0, 0.05, -0.03), "OF_matte", BLACK, r=0.0)
    m.text("ALIBUBBA", 0.2, (-0.55, 0.78, 0.286), "OF_satin", "#ffffff", depth=0.004)
    m.text("point relais (parfois)", 0.09, (0.85, 0.77, 0.286), "OF_satin", "#ffffff", depth=0.001)
    m.text("VOTRE COLIS EST EN ROUTE. LA ROUTE EST LONGUE.", 0.062, (0, 0.42, 0.272), "OF_satin", "#55585e", depth=0.0008)
    m.box((3.2, 0.045, 0.78), (0, 1.0, 0), "OF_oak", "#c79a68", r=0.008)
    # Balance avec un colis suspect, imprimante d'étiquettes, douchette.
    m.box((0.46, 0.06, 0.4), (-1.1, 1.055, 0.02), "OF_metal", INOX, r=0.008)
    parcel(m, (0.32, 0.24, 0.26), (-1.1, 1.087, 0), 12, TONES[0], 1)
    m.box((0.2, 0.1, 0.03), (-1.1, 1.08, 0.24), "OF_satin", DARK, rot=(-24, 0, 0), r=0.005)
    m.text("-3,2 kg", 0.036, (-1.1, 1.083, 0.2575), "OF_glow", "#ff5a3a", rot=(-24, 0, 0), depth=0.0003)
    for k in range(6):
        m.cyl(0.013, 0.003, (-1.17 + 0.03 * k, 1.23, 0.1312), "OF_matte", BLACK, axis="z", seg=10, bevel=0)
    register(m, (0.95, 1.023, -0.06), 0, DARK, ORANGE)
    terminal(m, (0.62, 1.023, 0.2))
    m.box((0.2, 0.17, 0.22), (0.3, 1.11, -0.12), "OF_satin", DARK, r=0.012)
    m.box((0.12, 0.002, 0.12), (0.3, 1.13, 0.04), "OF_matte", PAPER, rot=(34, 0, 0), r=0.0)
    with m.push((-0.05, 1.06, 0.12), (0, 30, 0)):
        m.box((0.06, 0.05, 0.1), (0, 0.06, 0.03), "OF_satin", ORANGE, rot=(-14, 0, 0), r=0.012)
        m.box((0.032, 0.11, 0.04), (0, 0.0, -0.02), "OF_satin", DARK, rot=(-14, 0, 0), r=0.01)
        m.tile(0.044, 0.012, (0, 0.073, 0.0815), "OF_glow", "#ff3a2a", rot=(-14, 0, 0))
    for k, tone in enumerate((ORANGE, "#d9c69c", "#c23b34")):
        m.torus(0.05, 0.02, (-0.55 + 0.05 * k, 1.045 + 0.042 * k, 0.16), "OF_satin", tone, seg=24, ring=6)


def shelf_frame(m, width: float, levels, depth: float, height: float) -> None:
    for x in (-width / 2, 0.0, width / 2):
        for z in (0.04, depth):
            m.box((0.05, height, 0.05), (x, height / 2, z), "OF_metal", "#2f5fa8", r=0.002, seg=1)
        for k in range(5):
            m.box((0.012, 0.03, depth * 1.02), (x, 0.25 + 0.42 * k, depth / 2 + 0.02), "OF_metal", "#2f5fa8", rot=(28 * (-1) ** k, 0, 0), r=0.0)
    for y in levels:
        for z in (0.05, depth):
            m.box((width, 0.08, 0.035), (0, y, z), "OF_metal", ORANGE, r=0.002, seg=1)
        m.box((width - 0.06, 0.02, depth - 0.02), (0, y + 0.045, depth / 2 + 0.02), "OF_planks", "#cdb48c", r=0.0)


@model("shops")
def parcel_rack(m) -> None:
    """Rayonnage lourd rempli à craquer, colis de toutes les tailles."""
    levels = (0.1, 0.72, 1.32, 1.9)
    shelf_frame(m, 3.0, levels, 0.66, 2.35)
    for j, y in enumerate(levels):
        x = -1.43
        k = 0
        room = 0.5 if j < 3 else 0.62
        while x < 1.38:
            w = m.random.uniform(0.2, 0.46)
            if x < 0 < x + w + 0.02:
                x = 0.04
                continue
            if x + w > 1.45:
                break
            h = m.random.uniform(0.14, room * 0.92)
            d = m.random.uniform(0.3, 0.5)
            kind = m.random.randrange(4)
            parcel(m, (w, h, d), (x + w / 2, y + 0.056, 0.4 + m.random.uniform(-0.05, 0.03)), m.random.uniform(-4, 4), TONES[(k + j) % 5], kind)
            if h < room * 0.5:
                h2 = m.random.uniform(0.1, room * 0.92 - h)
                parcel(m, (w * 0.8, h2, d * 0.8), (x + w / 2, y + 0.057 + h, 0.4), m.random.uniform(-14, 14), TONES[(k + j + 2) % 5], kind + 1)
            x += w + 0.025
            k += 1
        m.box((0.3, 0.07, 0.002), (-0.75, y, 0.68), "OF_matte", "#ffffff", r=0.0)
        m.text(("2019", "2021", "PERDUS", "« DEMAIN »")[j], 0.045, (-0.75, y, 0.6812), "OF_matte", "#1b1b1d", depth=0.0003)


@model("shops")
def parcel_lockers(m) -> None:
    """Consignes orange : l'écran a planté, les casiers aussi."""
    m.box((2.4, 2.1, 0.5), (0, 1.08, 0.26), "OF_satin", "#3a3e44", r=0.01)
    m.box((2.44, 0.1, 0.52), (0, 0.05, 0.26), "OF_matte", BLACK, r=0.0)
    rows = ((0.32, 0.36), (0.6, 0.18), (0.8, 0.18), (1.08, 0.34), (1.36, 0.18), (1.66, 0.38), (1.96, 0.18))
    for i in range(5):
        x = -0.96 + 0.48 * i
        if i == 2:
            continue
        for j, (y, h) in enumerate(rows):
            opened = (i, j) == (1, 3)
            tone = ORANGE if (i + j) % 3 else "#f4f1ea"
            if opened:
                m.box((0.43, h, 0.01), (x, y, 0.512), "OF_matte", "#0d0e10", r=0.0)
                m.box((0.015, h, 0.43), (x - 0.22, y, 0.72), "OF_satin", tone, r=0.003, seg=1)
                m.ball((0.2, 0.18, 0.16), (x + 0.03, y - 0.07, 0.5), "OF_fabric", "#4a4038", seg=16)
                for s in (-1, 1):
                    m.lathe([(0.035, 0), (0, 0.06)], (x + 0.03 + s * 0.05, y - 0.0, 0.53), "OF_fabric", "#4a4038", seg=8)
                    m.ball(0.011, (x + 0.03 + s * 0.035, y - 0.045, 0.578), "OF_glow", "#c8ff6a", seg=8)
                continue
            m.box((0.45, h + 0.0, 0.02), (x, y, 0.515), "OF_satin", tone, r=0.005, seg=1)
            m.box((0.05, 0.014, 0.012), (x + 0.16, y, 0.53), "OF_metal", STEEL, r=0.003, seg=1)
            m.text(str(10 * i + j + 1), 0.045, (x - 0.16, y + h * 0.2, 0.526), "OF_satin", "#1b1b1d" if tone != ORANGE else "#ffffff", depth=0.0003)
            m.led((x + 0.2, y + h * 0.25, 0.526), "#3ddc84" if (i * j) % 4 else "#ff4a3a", 0.01)
    m.box((0.46, 1.96, 0.02), (0, 1.1, 0.515), "OF_satin", ORANGE, r=0.006)
    m.box((0.38, 0.3, 0.03), (0, 1.4, 0.53), "OF_gloss", BLACK, rot=(-6, 0, 0), r=0.006)
    m.tile(0.34, 0.26, (0, 1.4, 0.5465), "OF_glow", "#1f4fd0", rot=(-6, 0, 0))
    m.text(":(", 0.09, (-0.1, 1.45, 0.5425), "OF_glow", "#ffffff", rot=(-6, 0, 0), depth=0.0003)
    m.text("Casier introuvable", 0.027, (0, 1.36, 0.552), "OF_glow", "#ffffff", rot=(-6, 0, 0), depth=0.0003)
    m.text("(vous êtes dedans)", 0.027, (0, 1.32, 0.556), "OF_glow", "#ffffff", rot=(-6, 0, 0), depth=0.0003)
    m.box((0.2, 0.1, 0.05), (0, 1.06, 0.54), "OF_satin", DARK, r=0.008)
    m.tile(0.12, 0.014, (0, 1.06, 0.5665), "OF_glow", "#ff3a2a")
    m.text("24H/24", 0.09, (0, 0.75, 0.526), "OF_satin", "#ffffff", depth=0.0005)
    m.text("(sauf jours en -di)", 0.034, (0, 0.67, 0.526), "OF_satin", "#ffffff", depth=0.0005)


@model("shops")
def parcel_pile(m) -> None:
    """Montagne de colis « livraison en 24 h »."""
    layout = ((-0.62, 0.0, 0.0), (0.0, 0.0, -0.1), (0.6, 0.0, 0.02), (-0.36, 0.0, 0.52), (0.33, 0.0, 0.5), (-0.34, 1, -0.02), (0.28, 1, -0.06), (0.02, 1, 0.42), (0.02, 2, 0.02))
    heights = [0.0, 0.42, 0.78]
    for k, (x, level, z) in enumerate(layout):
        w, h, d = 0.56 - 0.03 * (k % 3), (0.42, 0.36, 0.3)[int(level)], 0.46
        parcel(m, (w, h, d), (x, heights[int(level)] + 0.001, z), (-1) ** k * (4 + 3 * (k % 3)), TONES[k % 5], k)
    parcel(m, (0.24, 0.16, 0.2), (0.1, 1.082, 0.06), 24, TONES[2], 1)
    parcel(m, (0.2, 0.12, 0.3), (-0.85, 0.0, 0.62), 40, TONES[3], 2)
    m.box((0.22, 0.012, 0.18), (0.72, 0.006, 0.62), "OF_cardboard", "#b8946a", rot=(0, 30, 0), r=0.0)
    m.text("CHAT (vivant)", 0.05, (0.02, 0.6, 0.655), "OF_matte", "#1b1b1d", rot=(0, 10, 0), depth=0.0005)


@model("shops")
def parcel_conveyor(m) -> None:
    """Convoyeur à rouleaux : tout part vers une trappe marquée « ? »."""
    for s in (-1, 1):
        m.box((2.8, 0.12, 0.04), (0, 0.72, s * 0.3), "OF_metal", "#2f5fa8", r=0.004, seg=1)
        for x in (-1.2, 0.0, 1.2):
            m.box((0.05, 0.68, 0.05), (x, 0.34, s * 0.3), "OF_metal", STEEL, r=0.003, seg=1)
    for x in (-1.2, 0.0, 1.2):
        m.box((0.04, 0.04, 0.56), (x, 0.2, 0), "OF_metal", STEEL, r=0.0)
    for k in range(27):
        m.cyl(0.03, 0.56, (-1.33 + 0.102 * k, 0.76, 0), "OF_metal", STEEL, axis="z", seg=12, bevel=0)
    for k, (x, w, h, d) in enumerate(((-1.05, 0.4, 0.3, 0.36), (-0.45, 0.3, 0.2, 0.3), (0.05, 0.42, 0.24, 0.4), (0.62, 0.28, 0.34, 0.28))):
        parcel(m, (w, h, d), (x, 0.792, 0), (8, -12, 4, 16)[k], TONES[k], k + 1)
    m.box((0.5, 0.74, 0.72), (1.22, 1.1, 0), "OF_satin", DARK, r=0.012)
    m.box((0.02, 0.46, 0.54), (0.965, 1.02, 0), "OF_matte", "#050506", r=0.0)
    for k in range(7):
        m.box((0.006, 0.44, 0.068), (0.95, 1.03, -0.225 + 0.075 * k), "OF_rubber", "#26282b", rot=(0, 0, -5 + 3 * (k % 3)), r=0.0)
    m.text("?", 0.4, (1.22, 1.12, 0.362), "OF_satin", ORANGE, depth=0.004)
    m.cyl(0.04, 0.06, (1.22, 1.5, 0), "OF_glow", "#ff8a1a", seg=16)


@model("shops")
def queue_posts(m) -> None:
    """File d'attente à sangle pour zéro client."""
    for x in (-0.95, 0.0, 0.95):
        m.lathe([(0, 0), (0.16, 0), (0.16, 0.015), (0.05, 0.04), (0.03, 0.06), (0, 0.06)], (x, 0, 0), "OF_metal", BLACK, seg=28)
        m.cyl(0.027, 0.92, (x, 0.5, 0), "OF_chrome", STEEL, seg=16)
        m.cyl(0.036, 0.09, (x, 0.95, 0), "OF_satin", BLACK, seg=16)
    for x in (-0.475, 0.475):
        m.box((0.88, 0.05, 0.003), (x, 0.95, 0), "OF_fabric", ORANGE, r=0.0)
    m.box((0.3, 0.2, 0.012), (0, 1.12, 0), "OF_satin", ORANGE, r=0.004)
    m.text("ATTENTE", 0.05, (0, 1.155, 0.0065), "OF_satin", "#ffffff", depth=0.0003)
    m.text("2 À 400 JOURS", 0.034, (0, 1.09, 0.0065), "OF_satin", "#ffffff", depth=0.0003)


@model("shops")
def parcel_window(m) -> None:
    """Étalage : colis géant ouvert, écran plat façon enclume."""
    parcel(m, (0.7, 0.5, 0.5), (-0.8, 0, 0), 6, TONES[0], 1)
    parcel(m, (0.5, 0.36, 0.4), (-0.75, 0.502, 0), -10, TONES[2], 2)
    parcel(m, (0.9, 0.3, 0.5), (0.65, 0, 0), -4, TONES[1], 1)
    with m.push((0.62, 0.302, 0.0), (0, -8, 0)):
        for s in (-1, 1):
            m.box((0.8, 0.5, 0.006), (0, 0.25, s * 0.2), "OF_cardboard", TONES[2], r=0.0)
            m.box((0.006, 0.5, 0.4), (s * 0.4, 0.25, 0), "OF_cardboard", TONES[2], r=0.0)
            m.box((0.8, 0.006, 0.18), (0, 0.53, s * 0.28), "OF_cardboard", TONES[2], rot=(s * 24, 0, 0), r=0.0)
        for k in range(26):
            m.ball((0.06, 0.05, 0.05), (m.random.uniform(-0.34, 0.34), 0.47 + m.random.uniform(0, 0.04), m.random.uniform(-0.15, 0.15)), "OF_matte", "#f0ede2", seg=6)
        m.side([(-0.1, 0.0), (0.1, 0.0), (0.05, 0.06), (0.05, 0.12), (0.1, 0.18), (-0.1, 0.18), (-0.05, 0.12), (-0.05, 0.06)], 0.42, (0, 0.48, 0), mat="OF_metal", color="#3a3e44", r=0.006)
    m.text("TÉLÉ 4K*", 0.12, (0.62, 0.62, 0.225), "OF_matte", "#c23b34", rot=(0, -8, 0), depth=0.0006)
    m.text("*4 kilos", 0.055, (0.62, 0.5, 0.225), "OF_matte", "#1b1b1d", rot=(0, -8, 0), depth=0.0006)
