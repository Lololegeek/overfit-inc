"""Matériel du garage : baie 42U, équipements 19 pouces, poste de travail."""

from __future__ import annotations

import math

import pc_parts as pc
from kit import Vector, noise, shade
from make_machines import server_face
from make_office import castor_base, office_seat
from registry import model

U = 0.04445
# Carte mère debout dans le boîtier : composants vers −x, E/S vers l'arrière.
BOARD_TURN = (90, 0, 90)
BLACK = "#17181a"
STEEL = "#aeb3b9"


def equipment(m, units: int, depth: float, kind: int) -> None:
    """Équipement 19 pouces : façade dans le plan z = 0, caisson derrière."""
    h = U * units
    m.grounded = False
    m.box((0.44, h - 0.003, depth), (0, h / 2, -depth / 2 - 0.008), "OF_metal", "#7d8389", r=0.001, seg=1)
    with m.push(scale=1.0):
        server_face(m, 0.0, units, 0.008, kind)
    for s in (-1, 1):
        m.screws([(s * 0.233, h * t, 0.0125) for t in ((0.5,) if units == 1 else (0.2, 0.8))], 0.0032)
    # Arrière : grille, prises, voyant.
    m.vents(0.26, h - 0.014, (0.05, h / 2, -depth - 0.0085), 22, rot=(0, 180, 0), vertical=True)
    m.box((0.028, 0.022, 0.006), (-0.17, h / 2, -depth - 0.009), "OF_matte", "#070708", r=0.002)
    m.tile(0.005, 0.005, (-0.14, h / 2, -depth - 0.011), "OF_glow", "#3ddc84", rot=(0, 180, 0))


@model("hardware")
def server_1u(m) -> None:
    equipment(m, 1, 0.7, 0)


@model("hardware")
def server_2u(m) -> None:
    equipment(m, 2, 0.7, 0)


@model("hardware")
def switch_1u(m) -> None:
    equipment(m, 1, 0.29, 2)
    for k in range(9):
        x = -0.185 + 0.029 * k
        tone = ("#2a66b0", "#c9812c", "#3f8f52", "#b83a34", "#d8dadc")[k % 5]
        m.box((0.011, 0.01, 0.014), (x, U * 0.32, 0.015), "OF_satin", shade(tone, 0.8), r=0.001, seg=1)
        m.tube([(x, U * 0.32, 0.02), (x, U * 0.2, 0.045), (x + 0.02, -0.04, 0.05), (0.2 + 0.003 * k, -0.075, 0.035), (0.222, -0.12 - 0.012 * k, 0.012)], 0.0027, "OF_rubber", tone, seg=6, smooth=5)


@model("hardware")
def ups_3u(m) -> None:
    equipment(m, 3, 0.6, 1)
    m.box((0.12, 0.05, 0.004), (-0.12, U * 2.1, 0.011), "OF_gloss", "#0b0d10", r=0.002)
    m.text("99 %", 0.022, (-0.135, U * 2.1, 0.0135), "OF_glow", "#6bffa8", depth=0.0003)
    m.box((0.02, 0.012, 0.001), (-0.082, U * 2.1, 0.0137), "OF_glow", "#6bffa8", r=0.0)
    for k in range(4):
        m.cyl(0.006, 0.004, (-0.02 + 0.022 * k, U * 2.1, 0.012), "OF_satin", ("#3f8f52", "#6d7278", "#6d7278", "#b83a34")[k], axis="z", seg=16)
    m.text("ONDULEUR (ESPOIR)", 0.013, (0.0, U * 0.35, 0.0105), "OF_satin", "#9aa0a8", depth=0.0003)


@model("hardware")
def blank_panel_1u(m) -> None:
    m.grounded = False
    m.box((0.482, U - 0.0015, 0.002), (0, U / 2, 0.001), "OF_satin", "#1c1e21", r=0.0)
    for s in (-1, 1):
        m.tile(0.006, 0.006, (s * 0.233, U / 2, 0.0022), "OF_metal", STEEL)
    m.tile(0.4, 0.003, (0, U / 2, 0.0022), "OF_satin", "#26282c")


@model("hardware")
def server_rack_42u(m) -> None:
    height, width, depth = 2.0, 0.6, 1.0
    dark = "#1d1f22"
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((0.04, height - 0.06, 0.05), (sx * (width / 2 - 0.02), height / 2 + 0.02, sz * (depth / 2 - 0.025)), "OF_satin", dark, r=0.004)
            m.cyl(0.03, 0.03, (sx * 0.23, 0.03, sz * 0.4), "OF_rubber", "#101113", axis="x", seg=20)
            m.box((0.05, 0.02, 0.05), (sx * 0.23, 0.058, sz * 0.4), "OF_metal", "#6d7278", r=0.003)
        # Montants perforés avec repères tous les U.
        m.box((0.022, 42 * U + 0.01, 0.02), (sx * 0.243, 0.1 + 21 * U, 0.412), "OF_metal", "#8f959c", r=0.0)
        m.box((0.022, 42 * U + 0.01, 0.02), (sx * 0.243, 0.1 + 21 * U, -0.36), "OF_metal", "#8f959c", r=0.0)
        m.box((0.002, height - 0.16, depth - 0.12), (sx * (width / 2 - 0.002), height / 2 + 0.01, 0), "OF_satin", "#17181b", r=0.0)
        m.vents(0.62, 0.5, (sx * (width / 2 + 0.0002), 1.4, 0), 18, rot=(0, sx * 90, 0))
        for k in range(42):
            m.tile(0.006, 0.006, (sx * 0.243, 0.1 + U * (k + 0.5), 0.4225), "OF_matte", "#08090a")
    for y in (0.085, height - 0.02):
        m.box((width, 0.04, depth), (0, y, 0), "OF_satin", dark, r=0.005)
    m.vents(0.4, 0.5, (0, height + 0.0002, 0), 16, rot=(-90, 0, 0))
    # Porte vitrée entrouverte contre le flanc, porte arrière perforée.
    with m.push((-0.3, 1.02, 0.5), (0, -104, 0)):
        m.box((0.56, 1.86, 0.004), (0.29, 0, 0), "OF_glass_dark", "#2e363c", r=0.0)
        for x in (0.015, 0.575):
            m.box((0.035, 1.9, 0.022), (x, 0, 0), "OF_satin", dark, r=0.004)
        for y in (-0.935, 0.935):
            m.box((0.58, 0.035, 0.022), (0.295, y, 0), "OF_satin", dark, r=0.004)
        m.box((0.016, 0.16, 0.03), (0.565, 0, 0.022), "OF_chrome", STEEL, r=0.004)
    m.box((0.54, 1.86, 0.006), (0, 1.02, -0.495), "OF_satin", "#17181b", r=0.0)
    m.vents(0.46, 1.7, (0, 1.02, -0.4985), 60, rot=(0, 180, 0))
    # Goulotte de câbles à l'arrière et bandeau du constructeur.
    for k in range(6):
        m.tube([(0.2 + 0.008 * k, 1.9, -0.44), (0.21 + 0.007 * k, 1.1, -0.45), (0.19 + 0.01 * k, 0.12, -0.44)], 0.004, "OF_rubber", ("#2a66b0", "#c9812c", "#1a1b1e")[k % 3], seg=5, smooth=3)
    m.text("OVERFIT RACK", 0.022, (0, height - 0.02, 0.5015), "OF_satin", "#c9ccd0", depth=0.0006)


@model("hardware")
def monitor_27(m) -> None:
    m.box((0.62, 0.36, 0.012), (0, 0.365, 0.004), "OF_satin", BLACK, r=0.004)
    m.box((0.4, 0.2, 0.034), (0, 0.35, -0.014), "OF_satin", "#202226", r=0.016, seg=3)
    m.vents(0.26, 0.03, (0, 0.42, -0.0315), 6, rot=(0, 180, 0))
    m.tile(0.604, 0.338, (0, 0.369, 0.0104), "Screen_Training", "#ffffff")
    m.box((0.62, 0.014, 0.004), (0, 0.192, 0.0115), "OF_satin", "#2a2c30", r=0.001)
    m.text("DALLE", 0.007, (0, 0.192, 0.0136), "OF_satin", "#9aa0a8", depth=0.0002)
    m.led((0.285, 0.192, 0.0136), "#4aa8ff", 0.004)
    m.cyl(0.018, 0.26, (0, 0.17, -0.05), "OF_metal", "#6d7278", seg=20)
    m.box((0.07, 0.07, 0.03), (0, 0.33, -0.035), "OF_satin", BLACK, r=0.005)
    m.box((0.24, 0.009, 0.18), (0, 0.0045, -0.02), "OF_metal", "#6d7278", r=0.004)
    m.cyl(0.03, 0.02, (0, 0.018, -0.05), "OF_satin", BLACK, seg=20)
    m.tube([(0.06, 0.29, -0.034), (0.04, 0.2, -0.075), (0.01, 0.06, -0.085), (0.0, 0.004, -0.11)], 0.0035, "OF_rubber", BLACK, seg=6, smooth=5)
    m.box((0.05, 0.05, 0.0006), (-0.27, 0.225, 0.0112), "OF_matte", "#ffe27a", rot=(0, 0, 5), r=0.0)
    m.text("rm -rf ?", 0.009, (-0.27, 0.228, 0.0117), "OF_matte", "#3a3a3a", rot=(0, 0, 5), depth=0.0001)


@model("hardware")
def pc_tower(m) -> None:
    """Le vrai montage : mêmes pièces que celles de l'atelier."""
    pc.case_frame(m)
    with m.push((0.079, 0.29, -0.1), BOARD_TURN):
        pc.motherboard(m)
        with m.push((-0.03, 0.0066, -0.075)):
            pc.cooler(m)
        for x in (0.052, 0.072):
            with m.push((x, 0.0045, -0.07)):
                pc.ram(m, rgb=True)
        with m.push((0.003, 0.0065, 0.046), (0, 90, 0)):
            pc.gpu(m, 2, "#24272c", "#ff4a3a", "RADEOM")
        pc.cables(m, [(0.12, -0.004, 0.03), (0.15, 0.02, 0.01), (0.15, 0.03, -0.02), (0.114, 0.016, -0.02)], 8, ("#1a1b1e", "#b04ad0"), spread=(0, 0, 0.0045))
        pc.cables(m, [(0.09, 0.0, 0.16), (0.12, 0.1, 0.13), (0.09, 0.15, 0.08), (0.062, 0.135, 0.05)], 6, ("#1a1b1e", "#ff4a3a"), spread=(0.004, 0, 0))
    with m.push((0.0, 0.026, -0.145)):
        pc.psu(m)
    for y in (0.2, 0.335):
        pc.fan(m, 0.12, (-0.01, y, 0.2), (90, 0, 0), glow=True)
    m.box((0.004, 0.004, 0.36), (-0.09, 0.456, 0), "OF_glow", "#a86bff", r=0.0)
    m.box((0.004, 0.3, 0.004), (-0.09, 0.29, 0.212), "OF_glow", "#59b8ff", r=0.0)
    pc.fan(m, 0.12, (-0.01, 0.365, -0.208), (90, 0, 0))
    with m.push((-0.1055, 0.25, 0)):
        pc.case_glass(m)


@model("hardware")
def keyboard_mouse(m) -> None:
    m.box((0.9, 0.003, 0.38), (0, 0.0015, 0), "OF_fabric", "#202227", r=0.0012, seg=1)
    m.tile(0.87, 0.002, (0, 0.0032, 0.18), "OF_satin", "#7b4fd0", rot=(-90, 0, 0))
    m.text("OVERFIT", 0.03, (0.36, 0.0032, 0.15), "OF_satin", "#7b4fd0", rot=(-90, 0, 0), depth=0.0002)
    with m.push((-0.12, 0.003, 0.0), (2.5, 0, 0)):
        m.box((0.445, 0.014, 0.14), (0, 0.009, 0), "OF_metal", "#2a2c31", r=0.005, seg=3)
        m.box((0.43, 0.002, 0.125), (0, 0.0165, 0), "OF_glow", "#3b2470", r=0.0)
        pitch = 0.0192
        for row, widths in enumerate(([1] * 15 + [1] * 7, [1] * 13 + [2] + [1] * 7, [1.5] + [1] * 12 + [1.5] + [1] * 7, [1.75] + [1] * 11 + [2.25] + [1] * 7, [2.25] + [1] * 10 + [2.75] + [1] * 7, [1.25, 1.25, 1.25, 6.25, 1.25, 1.25, 1.25, 1.25] + [1] * 7)):
            x = -0.2112
            for k, w in enumerate(widths):
                tone = "#c9402f" if (row, k) == (0, 0) else ("#33363d" if w == 1 else "#26282d")
                if row == 4 and k in (12, 14) or row == 3 and k in (13, 14, 15):
                    x += pitch * w
                    continue
                m.box((pitch * w - 0.0026, 0.0095, pitch - 0.0026), (x + pitch * w / 2, 0.022, -0.05 + 0.0198 * row), "OF_satin", tone, r=0.0022, seg=1, taper=0.86)
                x += pitch * w
        m.tube([(0, 0.01, -0.07), (0.02, 0.004, -0.13), (0.05, 0.003, -0.19)], 0.0024, "OF_rubber", "#7b4fd0", seg=6, smooth=5)
    with m.push((0.25, 0.003, 0.02)):
        def shell(p):
            p.y = max(-0.12, p.y) * (1 - 0.5 * max(0.0, p.z) ** 1.5)
            p.x *= 1 - 0.18 * math.cos(p.z * 5)
            return p
        m.ball((0.075, 0.062, 0.122), (0, 0.0075, 0), "OF_satin", "#1d1e22", seg=28, deform=shell)
        m.box((0.0015, 0.012, 0.055), (0, 0.033, 0.03 - 0.06), "OF_matte", "#050506", rot=(10, 0, 0), r=0.0)
        m.cyl(0.009, 0.007, (0, 0.029, -0.032), "OF_glow", "#7b4fd0", axis="x", seg=16)
        m.tube([(0, 0.01, -0.058), (-0.01, 0.004, -0.11), (-0.03, 0.003, -0.19)], 0.0022, "OF_rubber", "#1a1b1e", seg=6, smooth=5)


@model("furniture")
def office_chair(m) -> None:
    """La chaise du fondateur : cuir usé et un bout de ruban adhésif."""
    office_seat(m, "OF_leather")
    m.cushion((0.5, 0.092, 0.492), (0, 0.4655, 0.01), "OF_leather", "#2b2a2c", puff=0.18, n=9, square=6)
    with m.push((0, 0.8, -0.215), (82, 0, 0)):
        def back(u, v):
            return 0.028 * (u * u) - 0.022 * math.cos(v * 1.9)
        m.grid(0.46, 0.54, lambda u, v: back(u, v) - 0.012, mat="OF_satin", color="#1b1c1f", n=12, thickness=0.02)
        for k in range(4):
            m.cushion((0.42, 0.055, 0.125), (0, 0.012, -0.19 + 0.125 * k), "OF_leather", "#2b2a2c", puff=0.35, n=7, square=6)
    m.box((0.11, 0.003, 0.05), (0.13, 0.515, 0.12), "OF_metal", "#9aa0a6", rot=(4, 24, 0), r=0.0)


@model("furniture")
def pallet_bed(m) -> None:
    """Deux palettes, un matelas, une couette en boule : la vie de fondateur."""
    from make_leisure import tuck
    for level, turn in ((0, 0), (1, 90)):
        y = 0.145 * level
        for z in (-0.58, 0.6):
            with m.push((0, y, z), (0, turn if level else 0, 0)):
                span, deep = (1.2, 1.56) if level else (1.56, 1.16)
                for k in range(3):
                    p = (k - 1) * (deep / 2 - 0.05)
                    m.box((span, 0.022, 0.1), (0, 0.011, p), "OF_planks", "#cbb591", r=0.003)
                    for x in (-0.5, 0.0, 0.5):
                        m.box((0.14, 0.078, 0.1), (x * (span - 0.14), 0.061, p), "OF_planks", "#d8c4a2", r=0.004)
                for k in range(8):
                    m.box((span, 0.022, 0.1), (0, 0.111, -deep / 2 + 0.05 + (deep - 0.1) * k / 7), "OF_planks", shade("#dcc8a6", m.random.uniform(0.86, 1.08)), r=0.003)
    tuck(m, (2.2, 0.17, 1.42), (0, 0.355, 0), "#c9c4b6", (0, 90, 0))
    for x, turn in ((-0.33, 5), (0.35, -7)):
        m.cushion((0.6, 0.16, 0.42), (x, 0.485, -0.82), "OF_fabric", "#dcd8cc", rot=(9, turn, 0), puff=0.5, n=12, square=4)

    def duvet(u, v):
        folds = 0.045 * noise.noise(Vector((u * 2.4, v * 3.0, 2.0))) + 0.028 * noise.noise(Vector((u * 6.0, v * 5.0, 5.0)))
        bunch = 0.09 * math.exp(-((v + 0.88) / 0.13) ** 2) * (1 + 0.4 * math.sin(u * 7))
        drop = 0.3 * max(0.0, abs(u) - 0.84) ** 1.2 * 6.0 + 0.26 * max(0.0, (v - 0.8) / 0.2) ** 1.5
        return 0.5 + folds + bunch - min(drop, 0.26)
    m.grid(1.62, 1.7, duvet, (0, 0, 0.4), "OF_fabric", "#3d6a70", 44, 0.02, rot=(0, -3, 0))
