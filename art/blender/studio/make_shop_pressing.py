"""Pressing Éclat : convoyeur à vêtements, nettoyage à sec, presse, linge plié."""

from __future__ import annotations

import math

import pc_parts as pc
from kit import shade
from make_machines import server_face
from registry import model
from shop_kit import BLACK, DARK, INOX, PAPER, STEEL, garment, lightbox, register, terminal

PINK = "#f15bb5"
MINT = "#bfe6dc"
LINEN = ("#ece6d8", "#8fb4d0", "#e08cb0", "#9cc09a", "#e0bb78")


def folded(m, at, count: int, tone_shift: int = 0, w: float = 0.3, d: float = 0.24) -> float:
    y = at[1]
    for k in range(count):
        h = m.random.uniform(0.042, 0.06)
        m.box((w * m.random.uniform(0.95, 1.02), h, d), (at[0], y + h / 2, at[2]), "OF_fabric", LINEN[(k + tone_shift) % 5], r=h * 0.45, seg=3, rot=(0, m.random.uniform(-2, 2), 0))
        y += h
    return y


@model("shops")
def pressing_counter(m) -> None:
    """Comptoir rétro rose et chrome, sonnette et chemises prêtes."""
    m.box((3.1, 0.94, 0.58), (0, 0.5, -0.03), "OF_gloss", "#f6e3ea", r=0.03, seg=4)
    m.box((3.0, 0.1, 0.54), (0, 0.05, -0.03), "OF_matte", BLACK, r=0.0)
    for k in range(5):
        m.box((3.12, 0.018, 0.012), (0, 0.24 + 0.05 * k, 0.262), "OF_chrome", STEEL, r=0.004)
    m.box((3.12, 0.16, 0.01), (0, 0.84, 0.262), "OF_gloss", PINK, r=0.003)
    m.text("ÉCLAT", 0.24, (-0.6, 0.63, 0.268), "OF_satin", "#d8388f", depth=0.008)
    m.text("costumes · serveurs · âmes", 0.085, (0.72, 0.62, 0.262), "OF_satin", "#8a3a68", depth=0.001)
    m.box((3.22, 0.05, 0.78), (0, 1.0, 0), "OF_gloss", "#fbf6f2", r=0.02, seg=4)
    m.box((3.23, 0.018, 0.79), (0, 1.0, 0), "OF_chrome", STEEL, r=0.008)
    register(m, (1.12, 1.025, -0.06), 0, "#8a3a68", "#f15bb5")
    terminal(m, (0.8, 1.025, 0.2))
    m.lathe([(0, 0), (0.05, 0), (0.05, 0.008), (0.044, 0.012), (0.036, 0.034), (0.014, 0.046), (0, 0.048)], (0.42, 1.025, 0.24), "OF_chrome", STEEL, seg=24)
    folded(m, (-0.95, 1.026, 0.02), 5)
    folded(m, (-0.58, 1.026, 0.0), 3, 2)
    m.box((0.32, 0.16, 0.01), (0.05, 1.11, 0.2), "OF_satin", "#8a3a68", rot=(-10, 0, 0), r=0.003)
    with m.push((0.05, 1.11, 0.2), (-10, 0, 0)):
        m.text("TICKET PERDU", 0.036, (0, 0.035, 0.0055), "OF_satin", "#ffffff", depth=0.0003)
        m.text("= COSTUME PERDU", 0.03, (0, -0.02, 0.0055), "OF_satin", "#ffd6ea", depth=0.0003)


@model("shops")
def garment_conveyor(m) -> None:
    """Convoyeur aérien : costumes, robes, housses... et un serveur bien repassé."""
    m.tube([(-1.55, 1.92, 0.25), (1.55, 1.92, 0.25), (1.72, 1.92, 0.42), (1.55, 1.92, 0.6), (-1.55, 1.92, 0.6), (-1.72, 1.92, 0.42)], 0.018, "OF_chrome", STEEL, seg=8, smooth=4, closed=True)
    for x in (-1.6, 0.0, 1.6):
        m.box((0.05, 2.05, 0.05), (x, 1.025, 0.42), "OF_metal", "#e9e7e2", r=0.004, seg=1)
        m.box((0.05, 0.04, 0.42), (x, 2.0, 0.42), "OF_metal", "#e9e7e2", r=0.004, seg=1)
        m.box((0.1, 0.03, 0.6), (x, 0.016, 0.42), "OF_metal", "#e9e7e2", r=0.004, seg=1)
    m.box((3.4, 0.05, 0.06), (0, 2.06, 0.42), "OF_metal", "#e9e7e2", r=0.004, seg=1)
    kinds = (("costume", "#2a3348"), ("robe", "#c2476e"), ("housse", "#e6eef2"), ("chemise", "#e9edf2"), ("manteau", "#8a6a48"), ("costume", "#4a4a4e"), ("housse", "#dfeaf0"), ("robe", "#3f8f7a"), ("chemise", "#f2c8d4"), ("costume", "#6a3a42"), ("manteau", "#39434a"))
    for k, (kind, tone) in enumerate(kinds):
        garment(m, (-1.45 + 0.29 * k, 1.91, 0.6), kind, tone, 72 + 8 * (k % 3))
    # Un serveur 2U pendu à son cintre, sous plastique, étiquette n° 404.
    with m.push((1.02, 1.9, 0.25), (0, 14, 0)):
        m.torus(0.016, 0.0025, (0, -0.012, 0), "OF_chrome", STEEL, axis="z", seg=14, ring=5, arc=260)
        m.tube([(-0.2, -0.12, 0), (0, -0.05, 0), (0.2, -0.12, 0), (-0.2, -0.12, 0)], 0.005, "OF_chrome", STEEL, seg=6)
        with m.push((0, -0.45, 0), (0, 0, 90)):
            m.box((0.5, 0.44, 0.08), (0, 0, 0), "OF_metal", "#5f656c", r=0.004)
            m.vents(0.44, 0.36, (0, 0, 0.041), 9)
        m.box((0.5, 0.62, 0.12), (0, -0.44, 0), "OF_glass", "#e9f2f6", r=0.02)
        m.box((0.13, 0.08, 0.002), (0.1, -0.2, 0.064), "OF_matte", "#ffd84a", rot=(0, 0, 5), r=0.0)
        m.text("N° 404", 0.03, (0.1, -0.2, 0.0655), "OF_matte", "#1b1b1d", rot=(0, 0, 5), depth=0.0002)
    m.box((0.3, 0.34, 0.16), (-1.6, 1.3, 0.5), "OF_satin", PINK, r=0.012)
    for k, tone in enumerate(("#3f8f52", "#c23b34")):
        m.cyl(0.03, 0.02, (-1.6, 1.36 - 0.1 * k, 0.588), "OF_gloss", tone, axis="z", seg=18)


@model("shops")
def dry_cleaner(m) -> None:
    """Grosse machine de nettoyage à sec : hublot, manomètres, tuyaux."""
    m.box((1.5, 1.95, 0.95), (0, 1.0, 0.48), "OF_satin", "#f2efe8", r=0.03, seg=3)
    m.box((1.52, 0.14, 0.97), (0, 0.07, 0.48), "OF_matte", BLACK, r=0.0)
    m.box((1.52, 0.08, 0.02), (0, 1.52, 0.955), "OF_gloss", PINK, r=0.004)
    m.text("ESSOREUSE À REGRETS", 0.075, (0.0, 1.62, 0.957), "OF_satin", "#8a3a68", depth=0.001)
    m.torus(0.36, 0.05, (-0.22, 0.95, 0.965), "OF_chrome", STEEL, axis="z", seg=48, ring=14)
    m.torus(0.3, 0.025, (-0.22, 0.95, 0.985), "OF_rubber", BLACK, axis="z", seg=44, ring=10)
    m.cyl(0.3, 0.004, (-0.22, 0.95, 0.958), "OF_metal", "#55595f", axis="z", seg=40, bevel=0)
    for k in range(9):
        a = k * 0.72
        m.cushion((0.24, 0.12, 0.1), (-0.22 + 0.17 * math.cos(a), 0.85 + 0.09 * math.sin(a), 0.99), "OF_fabric", ("#2a3348", "#c2476e", "#f4f1ea", "#3f8f7a")[k % 4], rot=(0, 0, 40 * k), puff=0.8, n=5, square=3)
    m.lathe([(0.0, 0.07), (0.16, 0.055), (0.28, 0.01), (0.3, 0.0)][::-1], (-0.22, 0.95, 1.01), "OF_glass", "#cfe6ee", seg=40, rot=(90, 0, 0))
    m.box((0.05, 0.2, 0.06), (0.2, 0.95, 1.01), "OF_chrome", STEEL, r=0.012)
    m.box((0.36, 0.42, 0.03), (0.5, 1.2, 0.965), "OF_satin", DARK, r=0.008)
    m.tile(0.28, 0.12, (0.5, 1.32, 0.9815), "OF_glow", "#123a2a")
    m.text("TACHES : 99", 0.036, (0.5, 1.32, 0.982), "OF_glow", "#6bffa8", depth=0.0003)
    for k in range(6):
        m.cyl(0.02, 0.016, (0.41 + 0.09 * (k % 3), 1.18 - 0.08 * (k // 3), 0.988), "OF_gloss", ("#3f8f52", "#e2b63a", "#c23b34", "#f0f0f0", "#f0f0f0", "#2f7fd0")[k], axis="z", seg=16)
    for k in range(3):
        x = 0.34 + 0.16 * k
        m.cyl(0.062, 0.03, (x, 0.82, 0.97), "OF_gloss", PAPER, axis="z", seg=26)
        m.torus(0.063, 0.008, (x, 0.82, 0.984), "OF_brass", "#c9a050", axis="z", seg=26, ring=6)
        m.box((0.005, 0.045, 0.003), (x + 0.008, 0.83, 0.987), "OF_matte", "#c23b34", rot=(0, 0, -30 + 40 * k), r=0.0)
    for k, tone in enumerate(("#c9a050", "#b8b4a8", "#c97a4a")):
        x = -0.5 + 0.42 * k
        m.tube([(x, 1.95, 0.3), (x, 2.3, 0.3), (x + 0.16, 2.42, 0.25), (x + 0.5, 2.42, 0.1), (x + 0.5, 2.42, 0.0)], 0.03, "OF_brass", tone, seg=12, smooth=4)
        m.torus(0.032, 0.012, (x, 2.02, 0.3), "OF_brass", shade(tone, 0.8), seg=16, ring=6)
    m.vents(0.5, 0.2, (0.4, 0.42, 0.956), 7)
    m.cyl(0.16, 0.42, (-0.52, 2.18, 0.7), "OF_metal", INOX, axis="x", seg=28, bevel=0.02)


@model("shops")
def steam_press(m) -> None:
    """Presse à repasser professionnelle, mâchoire entrouverte."""
    m.box((0.7, 0.12, 0.6), (0, 0.07, 0), "OF_metal", "#9fb6b0", r=0.02, seg=3)
    m.box((0.32, 0.72, 0.36), (0, 0.45, -0.1), "OF_metal", "#bcd3cc", r=0.03, seg=3)

    m.cushion((1.25, 0.08, 0.42), (0.04, 0.9, 0.08), "OF_fabric", "#e9e2cf", puff=0.25, n=9, square=5)
    m.box((1.2, 0.04, 0.38), (0.04, 0.85, 0.08), "OF_metal", INOX, r=0.015)
    m.box((0.62, 0.012, 0.3), (0.05, 0.947, 0.08), "OF_fabric", "#dfe9f2", rot=(0, 3, 0), r=0.004)
    with m.push((0.0, 1.0, -0.26), (-34, 0, 0)):
        m.box((1.22, 0.1, 0.42), (0.04, 0.05, 0.34), "OF_chrome", STEEL, r=0.035, seg=4)
        m.box((0.9, 0.05, 0.26), (0.04, 0.12, 0.34), "OF_satin", "#bcd3cc", r=0.02, seg=3)
        m.tube([(-0.5, 0.1, 0.56), (-0.5, 0.12, 0.66), (0.58, 0.12, 0.66), (0.58, 0.1, 0.56)], 0.016, "OF_satin", BLACK, seg=10)
    for s in (-1, 1):
        m.tube([(s * 0.14, 0.75, -0.24), (s * 0.14, 1.02, -0.32), (s * 0.14, 1.1, -0.12)], 0.022, "OF_metal", STEEL, seg=10)
    m.cyl(0.06, 0.03, (0.0, 0.62, 0.09), "OF_gloss", PAPER, axis="z", seg=24)
    m.torus(0.061, 0.007, (0, 0.62, 0.105), "OF_brass", "#c9a050", axis="z", seg=24, ring=6)
    for s in (-1, 1):
        m.box((0.16, 0.03, 0.2), (s * 0.18, 0.15, 0.3), "OF_rubber", BLACK, rot=(14, 0, 0), r=0.008)
    m.tube([(0.16, 0.3, -0.2), (0.36, 0.26, -0.28), (0.4, 0.02, -0.34)], 0.018, "OF_rubber", "#c23b34", seg=8, smooth=5)


@model("shops")
def linen_shelf(m) -> None:
    """Étagère de linge plié, papier de soie et un serveur propre."""
    for x in (-0.86, 0.0, 0.86):
        m.box((0.03, 2.0, 0.42), (x, 1.0, 0.22), "OF_satin", "#fbf6f2", r=0.004, seg=1)
    for j in range(6):
        y = 0.06 + 0.38 * j
        m.box((1.74, 0.03, 0.42), (0, y, 0.22), "OF_satin", "#fbf6f2", r=0.004, seg=1)
        m.box((1.74, 0.03, 0.006), (0, y, 0.433), "OF_gloss", PINK, r=0.0)
        if j == 5:
            break
        for i in range(4):
            x = -0.64 + 0.4 * i + (0.06 if i > 1 else 0.0)
            if (i, j) == (2, 3):
                m.box((0.34, 0.075, 0.32), (x, y + 0.055, 0.24), "OF_metal", "#5f656c", r=0.002)
                m.vents(0.3, 0.05, (x, y + 0.055, 0.4005), 4)
                m.led((x + 0.14, y + 0.07, 0.4005), "#3ddc84", 0.008)
                m.box((0.05, 0.08, 0.33), (x - 0.06, y + 0.055, 0.24), "OF_satin", PINK, r=0.002)
            else:
                folded(m, (x, y + 0.016, 0.24), 3 + (i * 3 + j) % 3, i + j, 0.33, 0.28)
    lightbox(m, (1.78, 0.16, 0.1), (0, 2.08, 0.2), "#ffe3f1", STEEL)
    m.text("PROPRE (EN APPARENCE)", 0.075, (0, 2.08, 0.252), "OF_satin", "#8a3a68", depth=0.001)


@model("shops")
def pressing_window(m) -> None:
    """Étalage : mannequin en costume et pyramide de lessive."""
    m.box((2.2, 0.16, 0.6), (0, 0.08, 0), "OF_gloss", "#fbf6f2", r=0.02, seg=3)
    m.cyl(0.018, 0.9, (-0.6, 0.6, 0), "OF_chrome", STEEL, seg=12)
    m.lathe([(0, 0.16), (0.17, 0.16), (0.17, 0.18), (0.03, 0.2), (0, 0.2)], (-0.6, 0, 0), "OF_chrome", STEEL, seg=28)
    ring = []
    for y, w, d in ((0.92, 0.19, 0.13), (1.05, 0.185, 0.125), (1.2, 0.165, 0.11), (1.35, 0.185, 0.12), (1.5, 0.215, 0.125), (1.6, 0.2, 0.105), (1.66, 0.09, 0.07), (1.74, 0.055, 0.055)):
        ring.append([(-0.6 + w * math.cos(a), y, d * math.sin(a)) for a in [2 * math.pi * j / 28 for j in range(28)]])
    m.loft(ring, mat="OF_fabric", color="#2a3348", sharp=70)
    m.ball((0.12, 0.05, 0.12), (-0.6, 1.76, 0), "OF_oak", "#b98a5a", seg=18)
    for s in (-1, 1):
        m.extrude([(0, 0), (s * 0.085, -0.05), (s * 0.065, -0.26), (0, -0.42)], 0.01, (-0.6, 1.62, 0.115), "OF_fabric", "#38445e", r=0.002, rot=(3, 0, 0))
    m.extrude([(-0.022, 0), (0.022, 0), (0.03, -0.3), (0, -0.35), (-0.03, -0.3)], 0.006, (-0.6, 1.6, 0.128), "OF_fabric", PINK, r=0.001, rot=(3, 0, 0))
    for j in range(4):
        for i in range(4 - j):
            tone = (PINK, "#59c8d8", "#ffd84a")[(i + j) % 3]
            x, y = 0.12 + 0.24 * i + 0.12 * j, 0.16 + 0.27 * j
            m.box((0.22, 0.265, 0.12), (x, y + 0.133, 0.0), "OF_gloss", tone, r=0.004, seg=1)
            m.cyl(0.07, 0.001, (x, y + 0.15, 0.0608), "OF_matte", "#ffffff", axis="z", seg=20, bevel=0)
            m.text("BULLE", 0.042, (x, y + 0.15, 0.0615), "OF_matte", "#2f4f9a", depth=0.0002)
            m.text("SPÉCULATIVE", 0.022, (x, y + 0.055, 0.0605), "OF_matte", "#1b1b1d", depth=0.0002)
