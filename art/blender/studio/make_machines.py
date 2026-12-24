"""Électroménager, serveurs et engins."""

from __future__ import annotations

import math

from kit import shade
from registry import model

BLACK = "#1b1c1f"
DARK = "#2a2c30"
STEEL = "#b4b8bd"


@model("props")
def vending_machine(m) -> None:
    m.box((0.9, 1.84, 0.76), (0, 0.98, -0.02), "Paint_satin", "#f2f2f2", r=0.012, seg=3)
    m.box((0.84, 0.06, 0.7), (0, 0.03, -0.02), "OF_matte", BLACK, r=0.003)
    m.box((0.62, 1.32, 0.03), (-0.1, 1.17, 0.36), "OF_matte", "#0e0f11", r=0.004)
    m.box((0.58, 1.26, 0.002), (-0.1, 1.17, 0.376), "OF_glow", "#33434f", r=0.0)
    m.box((0.58, 0.02, 0.012), (-0.1, 1.795, 0.384), "OF_glow", "#eaf6ff", r=0.0)
    tones = ("#c23b34", "#2a66b0", "#d9a52c", "#3f8f52", "#e6e2d6", "#7a3f86")
    for row in range(5):
        y = 0.59 + 0.245 * row
        m.box((0.58, 0.012, 0.03), (-0.1, y - 0.006, 0.39), "OF_metal", STEEL, r=0.002)
        for k in range(6):
            x = -0.342 + 0.097 * k
            tone = tones[(k * 2 + row * 3) % 6]
            if row < 2:
                m.cyl(0.031, 0.115, (x, y + 0.058, 0.4), "OF_metal", tone, seg=18, bevel=0.007)
                m.cyl(0.0315, 0.03, (x, y + 0.06, 0.4), "OF_satin", "#f2f0ea", seg=18, bevel=0, caps=False)
            else:
                m.cushion((0.074, 0.115, 0.03), (x, y + 0.06, 0.4), "OF_gloss", tone, puff=0.1, n=4, square=5)
                m.box((0.05, 0.03, 0.002), (x, y + 0.066, 0.4155), "OF_satin", "#f2f0ea", r=0.0)
            m.box((0.026, 0.012, 0.002), (x, y - 0.008, 0.406), "OF_matte", "#f0e8b8", r=0.0)
    m.box((0.6, 1.3, 0.006), (-0.1, 1.17, 0.44), "OF_glass", "#dfeaf0", r=0.002)
    for x, w, h, y in ((-0.41, 0.025, 1.34, 1.17), (0.21, 0.025, 1.34, 1.17)):
        m.box((w, h, 0.09), (x, y, 0.4), "OF_metal", "#3a3d42", r=0.004)
    for y in (0.51, 1.835):
        m.box((0.645, 0.025, 0.09), (-0.1, y, 0.4), "OF_metal", "#3a3d42", r=0.004)
    m.box((0.6, 0.18, 0.02), (-0.1, 0.28, 0.366), "OF_satin", "#0e0f11", r=0.006)
    m.box((0.56, 0.15, 0.012), (-0.1, 0.275, 0.38), "OF_satin", "#26282c", r=0.006, rot=(-7, 0, 0))
    m.text("POUSSEZ", 0.034, (-0.1, 0.28, 0.392), "OF_satin", "#c9ccd0", rot=(-7, 0, 0), depth=0.0005)
    m.box((0.17, 0.62, 0.02), (0.328, 1.28, 0.366), "OF_metal", "#33363c", r=0.006)
    m.box((0.12, 0.05, 0.004), (0.328, 1.53, 0.378), "OF_glow", "#123018", r=0.0)
    m.text("2,50", 0.034, (0.328, 1.53, 0.381), "OF_glow", "#7dff8c", depth=0.0004)
    for k in range(12):
        m.box((0.028, 0.022, 0.006), (0.292 + 0.036 * (k % 3), 1.455 - 0.029 * (k // 3), 0.378), "OF_satin", "#d8dadc", r=0.003)
    m.box((0.1, 0.06, 0.012), (0.328, 1.27, 0.378), "OF_satin", "#101113", r=0.004)
    m.box((0.075, 0.004, 0.004), (0.328, 1.275, 0.385), "OF_glow", "#4ad07a", r=0.0)
    m.box((0.05, 0.045, 0.014), (0.328, 1.17, 0.378), "OF_metal", STEEL, r=0.004)
    m.box((0.004, 0.028, 0.004), (0.328, 1.17, 0.386), "OF_matte", "#000000", r=0.0)
    m.box((0.075, 0.06, 0.01), (0.328, 1.05, 0.376), "OF_satin", "#0e0f11", r=0.005)
    m.cyl(0.011, 0.012, (0.328, 0.8, 0.366), "OF_chrome", STEEL, axis="z")


@model("props")
def fridge(m) -> None:
    m.box((0.7, 1.74, 0.58), (0, 0.93, -0.03), "OF_metal", "#aeb2b6", r=0.012, seg=3)
    m.box((0.66, 0.06, 0.56), (0, 0.03, -0.03), "OF_matte", BLACK, r=0.003)
    for y, h in ((0.655, 1.16), (1.525, 0.55)):
        m.box((0.694, h, 0.06), (0, y, 0.292), "OF_metal", "#c3c6c9", r=0.013, seg=4)
        m.box((0.68, h - 0.02, 0.012), (0, y, 0.258), "OF_rubber", "#3c3e42", r=0.0)
    for y0, y1 in ((0.72, 1.18), (1.3, 1.62)):
        m.tube([(0.29, y0, 0.32), (0.29, y0 + 0.012, 0.362), (0.29, y0 + 0.05, 0.37), (0.29, y1 - 0.05, 0.37), (0.29, y1 - 0.012, 0.362), (0.29, y1, 0.32)], 0.011, "OF_chrome", "#d2d5d8", smooth=4)
    m.box((0.075, 0.018, 0.003), (-0.26, 1.72, 0.3235), "OF_chrome", "#d2d5d8", r=0.001)
    # Post-it, dessin d'enfant et aimants : c'est un frigo de bureau.
    for x, y, tone, turn in ((-0.16, 1.0, "#ffe27a", 4), (-0.02, 1.06, "#ff9fb8", -6), (-0.14, 1.5, "#a9d4ff", 3)):
        m.box((0.08, 0.08, 0.001), (x, y, 0.3232), "OF_matte", tone, rot=(0, 0, turn), r=0.0)
        m.cyl(0.011, 0.007, (x, y + 0.03, 0.327), "OF_gloss", "#c23b34", axis="z", seg=16)
        for k in range(3):
            m.box((0.05, 0.004, 0.0006), (x, y + 0.008 - 0.016 * k, 0.3241), "OF_matte", "#555555", rot=(0, 0, turn), r=0.0)
    m.box((0.15, 0.2, 0.001), (0.06, 0.8, 0.3232), "OF_matte", "#f2efe4", rot=(0, 0, -3), r=0.0)
    m.text("PAS TOUCHE", 0.018, (0.06, 0.87, 0.3245), "OF_matte", "#c23b34", rot=(0, 0, -3), depth=0.0003)
    m.text("AU TOFU", 0.018, (0.06, 0.845, 0.3245), "OF_matte", "#c23b34", rot=(0, 0, -3), depth=0.0003)


def washer(m, body: str, drum: str) -> None:
    m.box((0.6, 0.83, 0.58), (0, 0.435, -0.01), "OF_satin", body, r=0.012, seg=3)
    m.box((0.58, 0.03, 0.54), (0, 0.015, -0.01), "OF_matte", BLACK, r=0.003)
    m.box((0.604, 0.025, 0.6), (0, 0.848, 0), "OF_satin", shade(body, 0.96), r=0.008)
    m.box((0.596, 0.12, 0.02), (0, 0.772, 0.284), "OF_satin", shade(body, 1.03), r=0.006)
    m.box((0.17, 0.075, 0.008), (-0.19, 0.772, 0.294), "OF_satin", shade(body, 0.93), r=0.006)
    m.cyl(0.036, 0.03, (0.03, 0.772, 0.305), "OF_chrome", "#cfd2d5", axis="z", bevel=0.006)
    m.box((0.004, 0.028, 0.004), (0.03, 0.787, 0.321), "OF_matte", BLACK, r=0.0)
    m.box((0.12, 0.042, 0.004), (0.17, 0.78, 0.295), "OF_gloss", "#0c0d0f", r=0.002)
    m.text("0:42", 0.03, (0.17, 0.78, 0.298), "OF_glow", "#ff8a4a", depth=0.0004)
    for k in range(4):
        m.cyl(0.0055, 0.004, (0.126 + 0.03 * k, 0.742, 0.295), "OF_satin", "#8d9297", axis="z", seg=12)
    m.torus(0.19, 0.028, (0, 0.42, 0.29), "OF_chrome", "#c9cdd1", axis="z", seg=44, ring=14)
    m.torus(0.152, 0.018, (0, 0.42, 0.296), "OF_rubber", "#26282b", axis="z", seg=40)
    m.lathe([(0, -0.1), (0.15, -0.09), (0.152, 0.0)], (0, 0.42, 0.287), "OF_metal", drum, seg=36, rot=(90, 0, 0))
    m.lathe([(0, 0.05), (0.07, 0.044), (0.13, 0.018), (0.152, 0.0)][::-1], (0, 0.42, 0.3), "OF_glass_dark", "#2c3a44", seg=36, rot=(90, 0, 0))
    m.box((0.03, 0.09, 0.03), (0.2, 0.42, 0.318), "OF_satin", "#dfe1e3", r=0.008)
    m.box((0.13, 0.07, 0.006), (0.2, 0.085, 0.282), "OF_satin", shade(body, 0.95), r=0.004)


@model("props")
def washing_machine(m) -> None:
    washer(m, "#e4e4e0", "#aeb3b8")
    for k, tone in enumerate(("#a8433c", "#3f6a9a", "#d8d2c0", "#3a3c42")):
        m.ball((0.12, 0.09, 0.08), (-0.05 + 0.035 * k, 0.36 + 0.022 * (k % 2), 0.27), "OF_fabric", tone, seg=12)


@model("props")
def dryer_server(m) -> None:
    washer(m, "#cfd2d4", "#33363b")
    for k in range(3):
        y = 0.93 + 0.082 * k
        m.box((0.48, 0.078, 0.5), (0, y - 0.03, -0.02), "OF_satin", "#1d1f23", r=0.003)
        m.vents(0.24, 0.05, (-0.08, y - 0.03, 0.2315), 12, vertical=True)
        for d in range(3):
            m.led((0.12 + 0.03 * d, y - 0.03, 0.232), ("#3ddc84", "#3ddc84", "#ffa23a")[(d + k) % 3], 0.008)
    m.tube([(0.18, 0.9, -0.28), (0.26, 0.7, -0.34), (0.2, 0.3, -0.33), (0.24, 0.02, -0.33)], 0.009, "OF_rubber", "#24508f", smooth=6)


def server_face(m, y: float, units: int, z: float, kind: int, detail: bool = True) -> None:
    """Façade d'un équipement 19 pouces, haut de `units` U."""
    h = 0.0445 * units
    m.box((0.482, h - 0.003, 0.02), (0, y + h / 2, z - 0.01), "OF_satin", ("#24262a", "#2f3237", "#1c1e21")[kind % 3], r=0.002, seg=1)
    for x in (-0.228, 0.228):
        m.box((0.018, h * 0.7, 0.012), (x, y + h / 2, z + 0.006), "OF_metal", "#6d7278", r=0.0)
    face = z + 0.0012
    if kind % 3 == 0:
        columns, rows = 6, max(1, units)
        for i in range(columns):
            for j in range(rows):
                cx, cy = -0.17 + 0.062 * i, y + h * (j + 0.5) / rows
                m.box((0.058, h / rows - 0.009, 0.004), (cx, cy, face), "OF_metal", "#4c5056", r=0.0)
                m.vents(0.034, h / rows - 0.018, (cx - 0.008, cy, face + 0.002), 4)
                m.led((cx + 0.02, cy, face + 0.003), "#3ddc84" if (i * 7 + j * 3 + int(y * 90)) % 11 else "#ffa23a", 0.0045)
    elif kind % 3 == 1:
        m.vents(0.34, h - 0.012, (-0.03, y + h / 2, face), 30, vertical=True)
        for k in range(3):
            m.led((0.17 + 0.014 * k, y + h * 0.6, face + 0.001), ("#4aa8ff", "#3ddc84", "#3ddc84")[k], 0.005)
        m.tile(0.03, 0.006, (0.184, y + h * 0.3, face + 0.001), "OF_satin", "#8d9297")
    else:
        for k in range(24):
            m.tile(0.0115, 0.0105, (-0.185 + 0.0145 * (k % 12) + (0.012 if k % 12 > 5 else 0), y + h * (0.32 if k < 12 else 0.68), face + 0.001), "OF_matte", "#050506")
            if k % 3:
                m.tile(0.0035, 0.002, (-0.187 + 0.0145 * (k % 12) + (0.012 if k % 12 > 5 else 0), y + h * (0.32 if k < 12 else 0.68) + 0.0072, face + 0.002), "OF_glow", "#5dff8f" if k % 5 else "#ffb84a")
        for k in range(4):
            m.tile(0.02, 0.02, (0.07 + 0.026 * k, y + h / 2, face + 0.001), "OF_chrome", "#8f9499")


def rack_body(m, height: float, width: float = 0.6, depth: float = 1.0) -> None:
    for sx in (-1, 1):
        # Flanc en deux tôles amovibles, avec leur joint, leurs loquets et leurs ouïes.
        m.box((0.004, height - 0.1, depth - 0.06), (sx * (width / 2 - 0.008), height / 2, 0), "OF_matte", "#0c0d0f", r=0.0)
        half = (height - 0.13) / 2
        for k in (0, 1):
            y = 0.085 + half * (k + 0.5)
            m.box((0.008, half - 0.008, depth - 0.112), (sx * (width / 2 - 0.004), y, 0), "OF_satin", "#43474e", r=0.002)
            m.vents(0.5, 0.07, (sx * (width / 2 + 0.0005), y + (half * 0.36 if k else -half * 0.36), 0), 5, rot=(0, sx * 90, 0))
            for sz in (-1, 1):
                m.cyl(0.011, 0.006, (sx * (width / 2 + 0.001), y - half * 0.42 * (-1 if k else 1), sz * 0.36), "OF_metal", "#9aa0a6", axis="x", seg=14)
        for sz in (-1, 1):
            m.box((0.05, height - 0.03, 0.05), (sx * (width / 2 - 0.026), height / 2, sz * (depth / 2 - 0.026)), "OF_satin", "#34373d", r=0.004)
        m.box((0.022, height - 0.12, 0.022), (sx * 0.246, height / 2, depth / 2 - 0.07), "OF_metal", "#8f9499", r=0.001)
        for sz in (-1, 1):
            m.cyl(0.026, 0.03, (sx * (width / 2 - 0.06), 0.015, sz * (depth / 2 - 0.08)), "OF_rubber", "#101113")
    for y in (0.055, height - 0.03):
        m.box((width, 0.055, depth), (0, y, 0), "OF_satin", "#34373d", r=0.004)
    # Porte arrière à deux battants perforés, avec sa poignée et son étiquette.
    back = -depth / 2
    m.box((width - 0.1, height - 0.12, 0.004), (0, height / 2, back + 0.02), "OF_matte", "#0a0b0c", r=0.0)
    leaf = (width - 0.106) / 2
    for sx in (-1, 1):
        x = sx * (leaf / 2 + 0.002)
        m.box((leaf, height - 0.12, 0.01), (x, height / 2, back + 0.01), "OF_satin", "#43474e", r=0.002)
        for k in range(4):
            m.vents(leaf - 0.06, (height - 0.3) / 4 - 0.03, (x, 0.15 + (height - 0.3) * (k + 0.5) / 4, back + 0.0045), 12, rot=(0, 180, 0))
        for y in (0.3, height / 2, height - 0.3):
            m.cyl(0.007, 0.06, (sx * (width / 2 - 0.047), y, back + 0.002), "OF_metal", "#9aa0a6", seg=10)
    m.box((0.026, 0.16, 0.014), (0.03, height * 0.52, back - 0.002), "OF_metal", "#8f9499", r=0.005)
    m.box((0.09, 0.05, 0.001), (-0.14, height - 0.115, back + 0.0045), "OF_satin", "#e8e4d8", r=0.0)
    m.box((0.49, height - 0.12, 0.004), (0, height / 2, depth / 2 - 0.1), "OF_matte", "#060607", r=0.0)
    m.vents(0.4, 0.4, (0, height - 0.0015, 0), 14, rot=(-90, 0, 0))


def fill_rack(m, bottom: float, top: float, z: float, seed: int) -> None:
    y, k = bottom, seed
    while y < top - 0.05:
        units = (2, 1, 2, 4, 1, 1, 2)[k % 7]
        if y + units * 0.0445 > top:
            units = 1
        server_face(m, y, units, z, (0, 1, 0, 0, 2, 1, 1)[k % 7])
        y += units * 0.0445 + 0.0005
        k += 1


@model("props")
def rack(m) -> None:
    rack_body(m, 2.0)
    fill_rack(m, 0.11, 1.92, 0.44, 0)
    for k in range(7):
        x = -0.262 + 0.004 * k
        tone = ("#2a66b0", "#c9812c", "#3f8f52", "#b83a34")[k % 4]
        y = 0.35 + 0.2 * k
        m.tube([(-0.17 + 0.03 * k, y, 0.45), (-0.17 + 0.03 * k, y - 0.03, 0.478), (x + 0.02, y - 0.06, 0.482), (x, y - 0.16, 0.47)], 0.0035, "OF_rubber", tone, seg=6, smooth=5)


@model("props")
def rack_rgb(m) -> None:
    rack_body(m, 2.2)
    fill_rack(m, 0.11, 2.12, 0.42, 2)
    for side in (-1, 1):
        m.box((0.012, 2.06, 0.01), (side * 0.274, 1.1, 0.503), "Paint_glow", "#ffffff", r=0.0)
        m.box((0.002, 2.0, 0.01), (side * 0.302, 1.1, 0.44), "Paint_glow", "#ffffff", r=0.0)
    m.box((0.54, 0.012, 0.01), (0, 2.135, 0.503), "Paint_glow", "#ffffff", r=0.0)
    m.box((0.53, 2.04, 0.004), (0, 1.1, 0.492), "OF_glass", "#6f7880", r=0.0)
    m.box((0.014, 0.18, 0.02), (0.235, 1.1, 0.508), "OF_chrome", "#cfd2d5", r=0.005)


@model("props")
def server_tower(m) -> None:
    m.box((0.235, 0.47, 0.49), (-0.004, 0.265, 0), "OF_satin", "#1a1c1f", r=0.005)
    for sx in (-1, 1):
        m.box((0.03, 0.025, 0.4), (sx * 0.08, 0.0125, 0), "OF_rubber", "#101113", r=0.005)
    m.box((0.004, 0.42, 0.43), (0.1145, 0.27, 0), "OF_matte", "#08090a", r=0.0)
    m.box((0.004, 0.2, 0.2), (0.1165, 0.34, -0.06), "OF_satin", "#15231c", r=0.0)
    m.box((0.02, 0.055, 0.3), (0.1185, 0.2, 0.0), "OF_satin", "#33363c", r=0.005)
    m.box((0.004, 0.008, 0.28), (0.128, 0.225, 0.0), "Paint_glow", "#ffffff", r=0.0)
    for k in range(4):
        m.box((0.012, 0.12, 0.007), (0.121, 0.36, 0.045 + 0.013 * k), "Paint_glow", "#d0d0d0", r=0.0)
    m.torus(0.038, 0.004, (0.123, 0.365, -0.06), "Paint_glow", "#ffffff", axis="x", seg=28, ring=6)
    for k in range(3):
        m.torus(0.056, 0.004, (-0.004, 0.12 + 0.135 * k, 0.249), "Paint_glow", "#ffffff", axis="z", seg=30, ring=6)
        for b in range(7):
            m.box((0.05, 0.016, 0.003), (-0.004 + 0.026 * math.cos(b * 0.898), 0.12 + 0.135 * k + 0.026 * math.sin(b * 0.898), 0.247), "OF_satin", "#2b2e33", rot=(24, 0, math.degrees(b * 0.898)), r=0.0)
        m.cyl(0.014, 0.01, (-0.004, 0.12 + 0.135 * k, 0.249), "OF_satin", "#17181b", axis="z")
    m.box((0.004, 0.43, 0.44), (0.1315, 0.27, 0), "OF_glass", "#5f6a72", r=0.0)
    m.vents(0.16, 0.36, (-0.004, 0.5005, 0), 12, rot=(-90, 0, 0))


@model("props")
def crt_tv(m) -> None:
    m.scan("Television_01", size=(0.62, 0.5, 0.48), tris=1918)
    # Console de monitoring en vert phosphore, dans le verre bombé.
    for k in range(7):
        m.tile(0.08 + 0.17 * m.random.random(), 0.009, (-0.12, 0.34 - 0.025 * k, 0.2235), "OF_glow", "#7dffa0")


@model("props")
def pallet(m) -> None:
    for z in (-0.44, 0.0, 0.44):
        for x in (-0.53, 0.0, 0.53):
            m.box((0.14, 0.078, 0.1), (x, 0.061, z), "OF_planks", "#d8c4a2", r=0.004)
        m.box((1.2, 0.022, 0.1), (0, 0.011, z), "OF_planks", "#cbb591", r=0.003)
    for x in (-0.53, 0.0, 0.53):
        m.box((0.14, 0.022, 1.0), (x, 0.111, 0), "OF_planks", "#cbb591", r=0.003, grain="z")
    for k in range(7):
        m.box((1.2, 0.022, 0.1), (0, 0.133, -0.45 + 0.15 * k), "OF_planks", shade("#dcc8a6", m.random.uniform(0.88, 1.08)), r=0.003)
    spots = [(-0.29, 0, -0.23, 0), (0.27, 0, -0.22, 90), (-0.28, 0, 0.24, 180), (0.28, 0, 0.23, 0)]
    for x, _y, z, turn in spots:
        m.scan("cardboard_box_01", (x, 0.144, z), rot=(0, turn, 0), size=(0.52, 0.36, 0.44) if turn % 180 == 0 else (0.44, 0.36, 0.52), tris=900)
    m.scan("cardboard_box_01", (-0.1, 0.5, 0.02), rot=(0, 12, 0), size=(0.52, 0.17, 0.44), tris=900)


@model("props")
def forklift(m) -> None:
    yellow = "#d39a1f"

    def tyre(x, z, r, w):
        m.lathe([(r * 0.55, -w / 2), (r * 0.9, -w / 2), (r, -w * 0.36), (r, w * 0.36), (r * 0.9, w / 2), (r * 0.55, w / 2)], (x, r, z), "OF_rubber", "#1c1c1e", seg=40, rot=(0, 0, -90))
        m.lathe([(0, -w * 0.32), (r * 0.5, -w * 0.32), (r * 0.57, -w * 0.45), (r * 0.57, w * 0.45), (r * 0.5, w * 0.32), (0, w * 0.32)], (x, r, z), "OF_satin", "#d8d4c8", seg=32, rot=(0, 0, -90))
        for k in range(6):
            a = k * math.pi / 3
            m.cyl(0.012, w * 0.76, (x, r + r * 0.3 * math.sin(a), z + r * 0.3 * math.cos(a)), "OF_metal", "#7d8288", axis="x", seg=8)
    for side in (-1, 1):
        tyre(side * 0.46, 0.55, 0.26, 0.2)
        tyre(side * 0.44, -0.58, 0.21, 0.16)
    m.side([(-0.86, 0.3), (-0.9, 0.55), (-0.84, 0.86), (-0.74, 0.92), (-0.3, 0.92), (-0.2, 0.62), (0.2, 0.36), (0.2, 0.22), (-0.32, 0.2), (-0.4, 0.36), (-0.76, 0.36)], 0.86, mat="OF_satin", color=yellow, r=0.035, seg=4)
    m.side([(-0.1, 0.22), (0.62, 0.22), (0.72, 0.5), (0.7, 0.88), (0.6, 0.92), (0.52, 0.5), (0.3, 0.38), (-0.1, 0.36)], 0.78, mat="OF_satin", color=yellow, r=0.02, seg=3)
    m.box((0.88, 0.32, 0.12), (0, 0.55, -0.87), "OF_satin", "#33363b", r=0.04, seg=4)
    m.box((0.7, 0.012, 0.62), (0, 0.372, 0.1), "OF_rubber", "#1c1d20", r=0.0)
    m.vents(0.5, 0.12, (0, 0.74, -0.873), 6, rot=(8, 180, 0))
    m.cushion((0.48, 0.13, 0.46), (0, 0.975, -0.38), "OF_leather", "#1d1e21", puff=0.15)
    m.cushion((0.46, 0.13, 0.5), (0, 1.24, -0.64), "OF_leather", "#1d1e21", rot=(80, 0, 0), puff=0.15)
    m.tube([(0, 0.85, 0.6), (0, 1.12, 0.33)], 0.022, "OF_satin", BLACK)
    m.torus(0.15, 0.013, (0, 1.13, 0.32), "OF_rubber", BLACK, rot=(48, 0, 0), seg=36)
    m.box((0.28, 0.02, 0.02), (0, 1.13, 0.32), "OF_satin", BLACK, rot=(48, 0, 0), r=0.006)
    for k in range(3):
        m.tube([(0.2 + 0.05 * k, 0.88, 0.58), (0.2 + 0.05 * k, 1.04, 0.52)], 0.006, "OF_metal", STEEL)
        m.ball(0.016, (0.2 + 0.05 * k, 1.05, 0.516), "OF_satin", ("#b83a34", BLACK, BLACK)[k], seg=12)
    for side in (-1, 1):
        x = side * 0.37
        m.tube([(x, 0.9, 0.62), (x, 1.95, 0.42), (x, 2.02, 0.3), (x, 2.02, -0.62), (x, 1.95, -0.72), (x, 0.88, -0.8)], 0.026, "OF_satin", "#26282c", smooth=0)
        m.cyl(0.05, 0.05, (x, 1.88, 0.5), "OF_satin", "#26282c", axis="z")
        m.cyl(0.043, 0.004, (x, 1.88, 0.527), "OF_glow", "#fff2d0", axis="z", bevel=0)
    for k in range(7):
        m.box((0.74, 0.022, 0.035), (0, 2.02, 0.26 - 0.14 * k), "OF_satin", "#26282c", r=0.004)
    m.cyl(0.045, 0.08, (0.28, 2.08, -0.6), "OF_glass_dark", "#d9731a")
    for side in (-1, 1):
        m.box((0.055, 2.05, 0.09), (side * 0.31, 1.07, 0.84), "OF_satin", "#2b2e33", r=0.006)
        m.box((0.045, 1.9, 0.07), (side * 0.25, 1.05, 0.85), "OF_metal", "#5c6167", r=0.005)
        m.box((0.13, 0.55, 0.035), (side * 0.25, 0.36, 0.965), "OF_metal", "#43474d", r=0.004)
        m.side([(0.0, 0.075), (0.0, 0.035), (0.95, 0.04), (0.95, 0.05), (0.15, 0.08)], 0.12, (side * 0.25, 0, 0.96), mat="OF_metal", color="#6d7278", r=0.004)
        for k in range(24):
            m.box((0.018, 0.026, 0.02), (side * 0.09, 0.6 + 0.052 * k, 0.88), "OF_metal", "#33363b", r=0.004, seg=1)
    for y in (0.25, 0.52):
        m.box((0.74, 0.06, 0.05), (0, y, 0.935), "OF_satin", "#2b2e33", r=0.005)
    for y in (0.18, 1.3, 2.06):
        m.box((0.66, 0.07, 0.05), (0, y, 0.82), "OF_satin", "#2b2e33", r=0.005)
    m.cyl(0.032, 1.5, (0, 0.95, 0.83), "OF_chrome", "#c4c8cc")
    m.text("OVERFIT", 0.13, (0.434, 0.64, -0.56), "OF_satin", "#1b1c1f", rot=(0, 90, 0), depth=0.001)
    m.text("OVERFIT", 0.13, (-0.434, 0.64, -0.56), "OF_satin", "#1b1c1f", rot=(0, -90, 0), depth=0.001)


@model("props")
def blast_door(m) -> None:
    grey = "#6f757b"
    m.torus(1.24, 0.09, (0, 1.3, 0.0), "OF_metal", "#4d5257", axis="z", seg=72, ring=8)
    m.lathe([(0, 0.2), (0.62, 0.2), (0.66, 0.16), (1.02, 0.14), (1.05, 0.1), (1.16, 0.08), (1.18, -0.16), (0, -0.16)][::-1], (0, 1.3, 0), "OF_metal", grey, seg=72, rot=(90, 0, 0))
    for k in range(12):
        a = 2 * math.pi * k / 12 + 0.26
        c, s = math.cos(a), math.sin(a)
        m.cyl(0.032, 0.05, (1.1 * c, 1.3 + 1.1 * s, 0.1), "OF_chrome", "#9ba0a6", axis="z", seg=6)
        with m.push((0, 1.3, 0.165), (0, 0, math.degrees(a))):
            m.box((0.34, 0.075, 0.05), (0.84, 0, 0), "OF_metal", "#8d9298", r=0.01)
            m.cyl(0.024, 0.2, (1.06, 0, 0.0), "OF_chrome", "#c4c8cc", axis="x")
    for k in range(24):
        a0, a1 = 2 * math.pi * k / 24, 2 * math.pi * (k + 1) / 24
        if k % 2 == 0:
            m.extrude([(0.66 * math.cos(a0), 0.66 * math.sin(a0)), (0.76 * math.cos(a0 + 0.1), 0.76 * math.sin(a0 + 0.1)), (0.76 * math.cos(a1 + 0.1), 0.76 * math.sin(a1 + 0.1)), (0.66 * math.cos(a1), 0.66 * math.sin(a1))],
                      0.002, (0, 1.3, 0.158), "OF_satin", "#c9a02a", r=0.0)
    m.cyl(0.16, 0.12, (0, 1.3, 0.25), "OF_metal", "#4d5257", axis="z", bevel=0.015)
    m.torus(0.46, 0.028, (0, 1.3, 0.36), "OF_satin", "#a8332c", axis="z", seg=48, ring=12)
    m.cyl(0.075, 0.12, (0, 1.3, 0.35), "OF_satin", "#a8332c", axis="z", bevel=0.012)
    for k in range(5):
        a = 2 * math.pi * k / 5 + math.pi / 2
        m.tube([(0.05 * math.cos(a), 1.3 + 0.05 * math.sin(a), 0.37), (0.45 * math.cos(a), 1.3 + 0.45 * math.sin(a), 0.36)], 0.02, "OF_satin", "#a8332c")
    for y in (0.75, 1.85):
        m.cyl(0.075, 0.34, (-1.24, y, 0.08), "OF_metal", "#4d5257", bevel=0.012)
        m.box((0.4, 0.17, 0.09), (-1.05, y, 0.14), "OF_metal", "#5c6167", r=0.015)
    m.text("07", 0.26, (0, 1.72, 0.202), "OF_satin", "#d8d4c8", depth=0.001)
