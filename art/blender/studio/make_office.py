"""Mobilier et matériel de bureau."""

from __future__ import annotations

import math

import kit  # noqa: F401  (charge bpy avant mathutils)
from mathutils import Vector, noise

from kit import shade, smooth_path
from registry import model

BLACK = "#1b1c1f"
DARK = "#2a2c30"
STEEL = "#b4b8bd"
WHITE = "#e8e8e4"
GREY = "#8b9097"


def castor_base(m, radius: float = 0.3, color: str = BLACK) -> None:
    """Piètement à cinq branches et roulettes doubles, avec vérin à gaz."""
    for k in range(5):
        with m.push(rot=(0, 72 * k + 18, 0)):
            m.side([(0.0, 0.075), (0.03, 0.115), (radius * 0.5, 0.1), (radius, 0.075), (radius, 0.058), (0.02, 0.062)], 0.042,
                   mat="OF_satin", color=color, r=0.008)
            m.cyl(0.007, 0.04, (0, 0.05, radius - 0.015), "OF_metal", STEEL)
            for side in (-1, 1):
                m.cyl(0.026, 0.017, (side * 0.014, 0.026, radius - 0.02), "OF_satin", "#141416", axis="x", bevel=0.005)
    m.cyl(0.032, 0.1, (0, 0.13, 0), "OF_satin", color)
    m.cyl(0.026, 0.13, (0, 0.23, 0), "OF_satin", color)
    m.cyl(0.014, 0.12, (0, 0.34, 0), "OF_chrome", "#d8dade")


@model("props")
def desk(m) -> None:
    m.box((1.6, 0.028, 0.8), (0, 0.756, 0), "OF_oak", r=0.004)
    for x in (-0.72, 0.72):
        m.box((0.05, 0.025, 0.7), (x, 0.729, 0), "OF_satin", DARK, r=0.004)
        for z in (-0.33, 0.33):
            m.box((0.045, 0.705, 0.045), (x, 0.365, z), "OF_satin", DARK, r=0.005)
            m.cyl(0.018, 0.014, (x, 0.007, z), "OF_matte", "#111214")
    m.box((1.4, 0.05, 0.025), (0, 0.71, -0.33), "OF_satin", DARK, r=0.004)
    # Caisson à tiroirs, passe-câble et goulotte.
    m.box((0.4, 0.5, 0.6), (0.47, 0.47, 0.02), "OF_satin", "#d9dadb", r=0.005)
    for k in range(3):
        m.box((0.386, 0.155, 0.018), (0.47, 0.305 + 0.162 * k, 0.328), "OF_satin", "#e4e5e5", r=0.003)
        m.box((0.13, 0.012, 0.02), (0.47, 0.355 + 0.162 * k, 0.345), "OF_metal", GREY, r=0.004)
    m.cyl(0.032, 0.006, (-0.5, 0.772, -0.3), "OF_satin", BLACK)
    m.box((1.0, 0.06, 0.1), (-0.15, 0.66, -0.29), "OF_satin", DARK, r=0.004)


@model("props")
def standing_desk(m) -> None:
    m.box((1.4, 0.026, 0.7), (0, 1.06, 0), "OF_oak", "#f2e6d6", r=0.005)
    for x in (-0.52, 0.52):
        m.box((0.08, 0.035, 0.6), (x, 0.03, 0), "OF_satin", "#dcdedf", r=0.012)
        m.box((0.09, 0.6, 0.06), (x, 0.34, 0), "OF_satin", "#dcdedf", r=0.006)
        m.box((0.072, 0.45, 0.044), (x, 0.8, 0), "OF_metal", "#cfd2d5", r=0.005)
        m.box((0.07, 0.03, 0.56), (x, 1.03, 0), "OF_satin", "#dcdedf", r=0.005)
        for z in (-0.27, 0.27):
            m.cyl(0.02, 0.014, (x, 0.007, z), "OF_matte", BLACK)
    m.box((1.0, 0.045, 0.04), (0, 1.02, 0), "OF_satin", "#dcdedf", r=0.004)
    m.box((0.12, 0.024, 0.05), (0.5, 1.036, 0.32), "OF_satin", BLACK, r=0.004)
    for k in range(4):
        m.cyl(0.005, 0.003, (0.462 + 0.02 * k, 1.037, 0.346), "OF_satin", "#e9e9e9", axis="z", seg=12)
    m.box((0.035, 0.012, 0.002), (0.545, 1.037, 0.346), "OF_glow", "#5ad1ff", r=0.001)
    m.tube([(0.2, 1.02, -0.2), (0.22, 0.6, -0.26), (0.1, 0.15, -0.3), (0.0, 0.01, -0.32)], 0.006, "OF_matte", BLACK, smooth=6)


def panel_screen(m, width: float, height: float, y: float, z: float, glow: str = "#5ad1ff") -> None:
    """Dalle allumée : fond, fenêtres et lignes de code en petites surfaces lumineuses."""
    m.box((width, height, 0.002), (0, y, z), "OF_glow", shade(glow, 0.13), r=0.0)
    m.box((width, height * 0.055, 0.001), (0, y + height * 0.472, z + 0.0015), "OF_glow", shade(glow, 0.4), r=0.0)
    row = height * 0.048
    for column, (left, wide) in enumerate(((-0.46, 0.42), (0.02, 0.44))):
        for k in range(15 if column == 0 else 6):
            length = wide * (0.25 + 0.7 * m.random.random()) * width
            tone = m.random.choice([glow, "#9be28f", "#ffd27a", "#e8eef5", "#ff8fb4"])
            m.box((length, row * 0.42, 0.001), (left * width + length / 2, y + height * 0.39 - row * 1.15 * k, z + 0.0015),
                  "OF_glow", shade(tone, 0.75), r=0.0)
    for k in range(9):
        h = height * (0.08 + 0.3 * abs(math.sin(k * 1.3 + 0.6)))
        m.box((width * 0.032, h, 0.001), (width * (0.06 + 0.047 * k), y - height * 0.44 + h / 2, z + 0.0015), "OF_glow",
              shade(glow, 0.95), r=0.0)


@model("props")
def monitor(m) -> None:
    m.box((0.62, 0.365, 0.016), (0, 0.365, 0.008), "OF_satin", BLACK, r=0.004)
    m.box((0.44, 0.24, 0.03), (0, 0.36, -0.012), "OF_satin", "#202226", r=0.012)
    panel_screen(m, 0.604, 0.342, 0.369, 0.0168)
    m.box((0.62, 0.016, 0.004), (0, 0.191, 0.0175), "OF_satin", DARK, r=0.001)
    m.led((0.29, 0.191, 0.0205), "#e8f6ff", 0.004)
    m.box((0.055, 0.3, 0.018), (0, 0.18, -0.045), "OF_metal", "#8f9398", r=0.006)
    m.box((0.08, 0.08, 0.03), (0, 0.33, -0.03), "OF_satin", BLACK, r=0.005)
    m.box((0.25, 0.01, 0.19), (0, 0.005, -0.02), "OF_metal", "#8f9398", r=0.004)
    m.vents(0.28, 0.03, (0, 0.44, -0.0275), 6, rot=(0, 180, 0))


@model("props")
def laptop(m) -> None:
    m.box((0.34, 0.013, 0.235), (0, 0.0075, 0), "OF_metal", "#a9adb2", r=0.005, seg=3)
    m.box((0.285, 0.0015, 0.1), (0, 0.0142, -0.035), "OF_matte", "#15161a", r=0.0)
    for row in range(5):
        for k in range(14):
            m.box((0.0168, 0.0022, 0.0152), (-0.1306 + 0.0201 * k, 0.0155, -0.074 + 0.0195 * row), "OF_satin", "#26282d", r=0.001, seg=1)
    m.box((0.11, 0.001, 0.07), (0, 0.0143, 0.068), "OF_metal", "#999da3", r=0.0004)
    with m.push((0, 0.0135, -0.113), (-14, 0, 0)):
        m.cyl(0.005, 0.28, (0, 0, 0), "OF_satin", BLACK, axis="x")
        m.box((0.34, 0.225, 0.006), (0, 0.115, -0.001), "OF_metal", "#a9adb2", r=0.003)
        m.box((0.33, 0.212, 0.001), (0, 0.116, 0.0022), "OF_gloss", "#0c0d0f", r=0.0)
        panel_screen(m, 0.312, 0.193, 0.117, 0.0034)
        m.cyl(0.0014, 0.001, (0, 0.2185, 0.003), "OF_gloss", "#22303f", axis="z", seg=8)
        m.text("O", 0.045, (0, 0.12, -0.0045), "OF_chrome", "#e8eaee", rot=(0, 180, 0), depth=0.0004)


def office_seat(m, paint: str) -> None:
    castor_base(m)
    m.box((0.2, 0.03, 0.24), (0, 0.405, 0), "OF_satin", BLACK, r=0.01)
    m.tube([(0.1, 0.405, 0.04), (0.2, 0.4, 0.06), (0.25, 0.395, 0.08)], 0.006, "OF_satin", BLACK, smooth=4)
    m.cushion((0.5, 0.09, 0.49), (0, 0.465, 0.01), paint, "#f2f2f2", puff=0.18, n=9, square=6)
    m.box((0.46, 0.022, 0.45), (0, 0.426, 0.01), "OF_satin", BLACK, r=0.01)
    # Dossier galbé : structure en plastique, garniture et montant.
    m.tube([(0, 0.4, -0.12), (0, 0.42, -0.24), (0, 0.58, -0.285), (0, 0.8, -0.26)], 0.022, "OF_satin", BLACK, smooth=6)
    for side in (-1, 1):
        m.tube([(side * 0.12, 0.4, 0), (side * 0.27, 0.41, 0), (side * 0.29, 0.5, -0.01), (side * 0.29, 0.63, -0.01)], 0.013,
               "OF_satin", BLACK, smooth=6)
        m.cushion((0.075, 0.035, 0.26), (side * 0.29, 0.645, 0.02), "OF_leather", "#26272b", puff=0.1, n=5, square=5)


@model("props")
def chair(m) -> None:
    office_seat(m, "Paint_fabric")

    def back(u, v):
        return 0.028 * (u * u) - 0.022 * math.cos(v * 1.9)
    m.grid(0.46, 0.52, lambda u, v: back(u, v) - 0.012, (0, 0.8, -0.215), "OF_satin", BLACK, 12, 0.02, rot=(82, 0, 0))
    m.grid(0.43, 0.49, lambda u, v: back(u, v) + 0.03 * (1 - u ** 6) * (1 - v ** 6), (0, 0.8, -0.215), "Paint_fabric", "#f2f2f2",
           16, 0.012, rot=(82, 0, 0))


@model("props")
def gaming_chair(m) -> None:
    castor_base(m, 0.33)
    m.box((0.24, 0.04, 0.26), (0, 0.405, 0), "OF_satin", BLACK, r=0.01)
    m.cushion((0.4, 0.11, 0.52), (0, 0.475, 0.02), "OF_leather", "#1d1e21", puff=0.12, square=6)
    for side in (-1, 1):
        m.cushion((0.11, 0.13, 0.5), (side * 0.225, 0.495, 0.02), "Paint_leather", "#f4f4f4", rot=(0, 0, side * 22), puff=0.1, square=5)
        m.tube([(side * 0.12, 0.4, 0), (side * 0.3, 0.42, 0), (side * 0.31, 0.62, 0)], 0.016, "OF_satin", BLACK, smooth=5)
        m.box((0.095, 0.03, 0.27), (side * 0.31, 0.66, 0.02), "OF_satin", "#17181a", r=0.013, seg=3)
        m.cyl(0.055, 0.03, (side * 0.245, 0.5, -0.24), "OF_satin", BLACK, axis="x", bevel=0.008)
    with m.push((0, 0.52, -0.25), (-9, 0, 0)):
        outline = [(-0.17, 0), (-0.26, 0.2), (-0.265, 0.42), (-0.19, 0.55), (-0.17, 0.78), (-0.1, 0.87), (0.1, 0.87), (0.17, 0.78),
                   (0.19, 0.55), (0.265, 0.42), (0.26, 0.2), (0.17, 0)]
        rounded = [(p.x, p.y) for p in smooth_path([(x, y, 0) for x, y in outline], 4, True)]
        m.extrude(rounded, 0.09, mat="OF_leather", color="#1d1e21", r=0.034, seg=4, sharp=80)
        m.cushion((0.25, 0.07, 0.5), (0, 0.33, 0.045), "OF_leather", "#26272b", rot=(90, 0, 0), puff=0.15, square=6)
        for side in (-1, 1):
            m.cushion((0.1, 0.06, 0.4), (side * 0.19, 0.34, 0.058), "Paint_leather", "#f4f4f4", rot=(90, side * 24, 0), puff=0.15)
            m.box((0.055, 0.1, 0.1), (side * 0.095, 0.7, 0.0), "OF_satin", "#0b0b0c", r=0.018, seg=3)
            m.tube([(side * 0.11, 0.18, 0.055), (side * 0.12, 0.45, 0.075), (side * 0.095, 0.66, 0.056)], 0.0022, "Paint_leather",
                   "#ffffff", seg=6, smooth=5)
        m.cushion((0.26, 0.08, 0.15), (0, 0.76, 0.075), "Paint_leather", "#f4f4f4", rot=(90, 0, 0), puff=0.25)
        m.cushion((0.3, 0.085, 0.17), (0, 0.14, 0.095), "Paint_leather", "#f4f4f4", rot=(90, 0, 0), puff=0.25)
        m.text("OVERFIT", 0.05, (0, 0.76, 0.118), "OF_leather", "#151517")


@model("props")
def beanbag(m) -> None:
    def sag(p):
        a = math.atan2(p.z, p.x)
        y = p.y + 0.5
        wide = 1.1 - 0.5 * max(0.0, y - 0.35) ** 1.3
        dent = 0.2 * math.exp(-((p.x / 0.3) ** 2 + ((p.z - 0.2) / 0.26) ** 2)) if y > 0.45 else 0.0
        q = Vector((p.x * wide, p.y - dent, p.z * wide - 0.3 * max(0.0, y - 0.4) ** 1.2))
        # Plis du cuir : creux longs près des coutures, plis fins où ça s'écrase.
        seam = abs(math.sin(a * 3)) ** 0.35
        fold = noise.noise(Vector((a * 1.6, y * 5.0, 3.1))) + 0.5 * noise.noise(Vector((a * 4.5, y * 13.0, 7.7)))
        q *= 0.985 + 0.015 * seam + 0.06 * fold * (0.35 + 0.65 * (1 - y))
        q.y = max(-0.42, q.y)
        return q
    m.ball((0.95, 0.86, 0.98), (0, 0.361, 0), "Paint_leather", "#e4e4e4", seg=96, deform=sag)
    # Passepoil le long des six coutures, et poignée au sommet.
    for k in range(6):
        a = math.pi * k / 3
        seam = []
        for i in range(1, 20):
            b = -math.pi / 2 + math.pi * i / 20
            q = sag(Vector((0.5 * math.cos(b) * math.cos(a), 0.5 * math.sin(b), 0.5 * math.cos(b) * math.sin(a))))
            seam.append((q.x * 0.956, 0.361 + q.y * 0.866, q.z * 0.986))
        m.tube(seam, 0.0065, "Paint_leather", "#7c7c7c", seg=6, smooth=2)
    top = sag(Vector((0, 0.5, 0)))
    m.tube([(-0.09, 0.355 + top.y * 0.86, top.z * 0.98), (-0.05, 0.4 + top.y * 0.86, top.z), (0.05, 0.4 + top.y * 0.86, top.z), (0.09, 0.355 + top.y * 0.86, top.z * 0.98)], 0.013,
           "Paint_leather", "#8a8a8a", seg=10, smooth=5)


@model("props")
def sofa(m) -> None:
    m.scan("sofa_02", size=(2.0, 0.86, 0.9), tris=5000, paint="scan", light=0.62)


@model("props")
def coffee_table(m) -> None:
    m.scan("modern_coffee_table_01", rot=(0, 90, 0), size=(1.0, 0.42, 0.56), tris=4000)


def books(m, x0: float, x1: float, y: float, z: float, height: float = 0.26) -> None:
    """Rangée de livres debout, dos vers +z, quelques-uns penchés."""
    x = x0
    tones = ["#7d2b2b", "#28465e", "#2f5a40", "#b88a3a", "#3c3a45", "#c9bfa8", "#8a4a2a", "#4e6a7a", "#a33c3c", "#e4ddcc"]
    while x < x1 - 0.05:
        w = 0.018 + 0.03 * m.random.random()
        h = height * (0.72 + 0.28 * m.random.random())
        d = 0.15 + 0.05 * m.random.random()
        tone = m.random.choice(tones)
        lean = -14 if m.random.random() < 0.06 else 0
        with m.push((x + w / 2 + (0.03 if lean else 0), y, z - d / 2), (0, 0, lean)):
            m.box((w, h, d), (0, h / 2, 0), "OF_satin", tone, r=0.003, seg=1)
            m.box((w * 0.8, h * 0.97, d * 0.99), (0, h / 2 + 0.003, -0.004), "OF_matte", "#e9e2d0", r=0.0)
            m.box((w * 1.01, 0.004, 0.002), (0, h * 0.82, d / 2), "OF_metal", "#d9b765", r=0.0)
            m.box((w * 0.62, h * 0.26, 0.0015), (0, h * 0.55, d / 2 + 0.0004), "OF_satin", shade(tone, 1.7), r=0.0)
        x += w + (0.045 if lean else 0.0015)


@model("props")
def bookshelf(m) -> None:
    for x in (-0.485, 0.485):
        m.box((0.03, 2.0, 0.35), (x, 1.0, 0), "OF_oak", r=0.003, grain="y")
    m.box((0.95, 1.92, 0.01), (0, 1.02, -0.165), "OF_oak", "#d2c3ae", r=0.0, grain="y")
    m.box((0.95, 0.07, 0.02), (0, 0.035, 0.15), "OF_oak", r=0.002)
    for k in range(6):
        y = 0.08 + 0.38 * k
        m.box((0.94, 0.026, 0.34), (0, y, 0), "OF_oak", r=0.002)
        if k == 5:
            break
        if k == 2:
            books(m, -0.46, -0.05, y + 0.013, 0.11)
            m.scan("concrete_cat_statue", (0.25, y + 0.013, 0.02), size=(0, 0.24, 0), tris=1200)
        elif k == 4:
            books(m, 0.0, 0.46, y + 0.013, 0.11)
            m.scan("potted_plant_04", (-0.27, y + 0.013, 0.02), size=(0, 0.22, 0), tris=1800)
        else:
            books(m, -0.46, 0.44 - 0.15 * (k == 0), y + 0.013, 0.11, 0.29)


@model("props")
def whiteboard(m) -> None:
    m.box((1.8, 1.1, 0.014), (0, 1.5, 0), "OF_gloss", "#f3f4f3", r=0.002)
    for y in (0.95, 2.05):
        m.box((1.84, 0.028, 0.026), (0, y, 0.002), "OF_metal", STEEL, r=0.004)
    for x in (-0.91, 0.91):
        m.box((0.028, 1.12, 0.026), (x, 1.5, 0.002), "OF_metal", STEEL, r=0.004)
        for y in (0.95, 2.05):
            m.box((0.04, 0.04, 0.03), (x, y, 0.002), "OF_satin", DARK, r=0.007)
    m.side([(0, 0), (0.075, 0), (0.08, 0.016), (0.07, 0.01), (0.01, 0.01), (0.0, 0.03)], 1.2, (0, 0.92, 0.012), mat="OF_metal", color=STEEL, r=0.001)
    for k, tone in enumerate(("#c43a3a", "#2a62b8", "#2b8a4a", "#1c1c1f")):
        m.cyl(0.008, 0.12, (-0.4 + 0.15 * k, 0.94, 0.055), "OF_satin", "#ececec", axis="x", seg=12)
        m.cyl(0.0085, 0.04, (-0.355 + 0.15 * k, 0.94, 0.055), "OF_satin", tone, axis="x", seg=12)
    m.box((0.13, 0.035, 0.05), (0.42, 0.95, 0.05), "OF_fabric", "#33363c", r=0.006)
    ink = 0.0085
    m.text("ROADMAP", 0.1, (-0.52, 1.92, ink), "OF_matte", "#1f4f9e", depth=0.0004)
    # Courbe de perte qui remonte : le surapprentissage, la spécialité maison.
    m.tube([(-0.8, 1.25, ink), (-0.8, 1.78, ink)], 0.004, "OF_matte", "#1c1c1f", seg=6)
    m.tube([(-0.82, 1.27, ink), (-0.12, 1.27, ink)], 0.004, "OF_matte", "#1c1c1f", seg=6)
    m.tube([(-0.78, 1.74, ink), (-0.68, 1.5, ink), (-0.5, 1.36, ink), (-0.15, 1.31, ink)], 0.0045, "OF_matte", "#2a62b8", seg=6, smooth=8)
    m.tube([(-0.78, 1.76, ink), (-0.66, 1.56, ink), (-0.5, 1.47, ink), (-0.32, 1.56, ink), (-0.15, 1.75, ink)], 0.0045, "OF_matte", "#c43a3a", seg=6, smooth=8)
    for k, tone in enumerate(("#ffe27a", "#ff9fb8", "#9fe0c0", "#ffd0a0", "#a9d4ff", "#ffe27a")):
        m.box((0.12, 0.12, 0.002), (0.22 + 0.17 * (k % 3), 1.8 - 0.17 * (k // 3), 0.009), "OF_matte", tone, rot=(3, 0, m.random.uniform(-6, 6)), r=0.0)
        for line in range(3):
            m.box((0.075, 0.005, 0.0006), (0.22 + 0.17 * (k % 3), 1.825 - 0.17 * (k // 3) - 0.022 * line, 0.0112), "OF_matte", "#4a4a4a", r=0.0)
    for k, label in enumerate(("[x] louer un garage", "[x] acheter un GPU", "[ ] faire un profit")):
        m.text(label, 0.055, (0.4, 1.38 - 0.1 * k, ink), "OF_matte", "#2b8a4a" if k < 2 else "#c43a3a", depth=0.0004)


@model("props")
def plant(m) -> None:
    m.scan("potted_plant_02", size=(0, 1.15, 0), tris=11000, drop=["dirt"])
    m.cyl(0.18, 0.02, (0, 0.4, 0), "OF_matte", "#3a2a1e", bevel=0.0)


@model("props")
def cactus(m) -> None:
    m.scan("planter_pot_clay", size=(0.26, 0.21, 0.26), tris=1500)
    m.cyl(0.1, 0.01, (0, 0.18, 0), "OF_matte", "#5a4634", bevel=0.0)
    ribs = 13

    def wave(a, _y):
        return 1.0 + 0.09 * math.cos(a * ribs)

    def column(radius, height, at, rot=(0, 0, 0)):
        profile = [(radius * 0.86, 0)]
        profile += [(radius * (0.92 + 0.08 * math.sin(t * 3)), height * t) for t in (0.15, 0.35, 0.55, 0.75)]
        profile += [(radius * math.cos(k * math.pi / 10), height - radius * 0.9 + radius * 0.9 * math.sin(k * math.pi / 10)) for k in range(5)]
        profile.append((0, height))
        m.lathe(profile, at, "OF_matte", "#4c7a45", seg=ribs * 4, rot=rot, sharp=180, wave=wave)
        with m.push(at, rot):
            for r in range(ribs):
                a = 2 * math.pi * r / ribs
                for k in range(int(height / 0.05)):
                    y = 0.04 + 0.05 * k
                    if y > height - radius * 0.7:
                        break
                    p = (radius * 1.05 * math.cos(a), y, -radius * 1.05 * math.sin(a))
                    m.cyl(0.0012, 0.026, (p[0] * 1.13, y + 0.004, p[2] * 1.13), "OF_matte", "#efe6c8", seg=3, bevel=0,
                          rot=(0, math.degrees(a), -80), r2=0.0002, caps=False)
    column(0.068, 0.6, (0, 0.17, 0))
    m.tube([(0.05, 0.45, 0), (0.12, 0.45, 0), (0.15, 0.5, 0)], 0.032, "OF_matte", "#4c7a45", seg=16, smooth=6)
    column(0.036, 0.19, (0.15, 0.48, 0))
    m.tube([(-0.05, 0.36, 0), (-0.1, 0.36, 0.01), (-0.125, 0.4, 0.015)], 0.026, "OF_matte", "#4c7a45", seg=16, smooth=6)
    column(0.03, 0.13, (-0.125, 0.39, 0.015))
    for k in range(9):
        a = k * 2.4
        m.ball((0.012, 0.036, 0.024), (0.012 * math.cos(a), 0.782, 0.012 * math.sin(a)), "OF_satin", "#d94f86", rot=(28, 40 * k, 0), seg=8)


@model("props")
def water_cooler(m) -> None:
    m.box((0.33, 0.95, 0.34), (0, 0.49, 0), "OF_satin", "#eceae4", r=0.02, seg=4)
    m.box((0.3, 0.03, 0.32), (0, 0.015, 0), "OF_matte", BLACK, r=0.004)
    m.box((0.27, 0.27, 0.012), (0, 0.76, 0.167), "OF_satin", "#c9ccce", r=0.02, seg=3)
    m.box((0.23, 0.21, 0.01), (0, 0.745, 0.172), "OF_satin", "#33373c", r=0.015)
    for x, tone in ((-0.055, "#2e6fd0"), (0.055, "#cf3d3a")):
        m.cyl(0.013, 0.05, (x, 0.82, 0.19), "OF_satin", "#e8e8e6", axis="z")
        m.cyl(0.009, 0.035, (x, 0.8, 0.21), "OF_satin", "#e8e8e6")
        m.box((0.028, 0.012, 0.04), (x, 0.842, 0.2), "OF_satin", tone, r=0.004)
    m.box((0.21, 0.022, 0.09), (0, 0.63, 0.205), "OF_satin", DARK, r=0.004)
    m.vents(0.18, 0.05, (0, 0.642, 0.205), 5, rot=(-90, 0, 0))
    m.box((0.27, 0.46, 0.006), (0, 0.33, 0.17), "OF_satin", "#e2e0da", r=0.006)
    m.cyl(0.13, 0.04, (0, 0.975, 0), "OF_satin", "#d8d6d0", r2=0.14)
    body = [(0.045, 0.985), (0.052, 1.0), (0.13, 1.045), (0.137, 1.07)]
    for k in range(4):
        y = 1.11 + 0.075 * k
        body += [(0.137, y), (0.13, y + 0.012), (0.13, y + 0.02), (0.137, y + 0.032)]
    body += [(0.137, 1.4), (0.12, 1.425), (0.0, 1.43)]
    m.lathe(body, mat="OF_glass_blue", color="#8fc6ea", seg=36, sharp=70)
    m.cyl(0.128, 0.25, (0, 1.19, 0), "OF_glass_blue", "#4f9fd6", bevel=0.01, seg=36)
    m.cyl(0.036, 0.16, (0.2, 0.75, 0.0), "OF_satin", "#dfe2e4")
    m.cyl(0.033, 0.03, (0.2, 0.655, 0.0), "OF_matte", "#f4f4f2", r2=0.036)


@model("props")
def coffee_machine(m) -> None:
    m.box((0.38, 0.5, 0.26), (0, 0.29, -0.045), "OF_metal", "#b9bcbf", r=0.018, seg=4)
    m.box((0.36, 0.035, 0.34), (0, 0.0275, 0), "OF_satin", BLACK, r=0.008)
    m.box((0.38, 0.15, 0.36), (0, 0.475, 0.0), "OF_metal", "#b9bcbf", r=0.02, seg=4)
    m.box((0.34, 0.3, 0.01), (0, 0.24, 0.086), "OF_satin", "#17181a", r=0.004)
    m.box((0.34, 0.012, 0.17), (0, 0.052, 0.09), "OF_metal", "#8d9195", r=0.003)
    m.vents(0.3, 0.13, (0, 0.0595, 0.09), 9, rot=(-90, 0, 0), vertical=True)
    m.box((0.12, 0.06, 0.004), (-0.09, 0.49, 0.181), "OF_gloss", "#0b0c0e", r=0.003)
    m.text("CAFE", 0.022, (-0.09, 0.5, 0.184), "OF_glow", "#ff9d4a", depth=0.0006)
    m.box((0.08, 0.004, 0.001), (-0.09, 0.478, 0.1836), "OF_glow", "#b05a20", r=0.0)
    for k in range(3):
        m.cyl(0.012, 0.008, (0.03 + 0.04 * k, 0.495, 0.183), "OF_chrome", "#d5d8db", axis="z")
    m.cyl(0.024, 0.02, (0.15, 0.45, 0.187), "OF_satin", BLACK, axis="z", bevel=0.005)
    m.cyl(0.034, 0.04, (0, 0.385, 0.1), "OF_chrome", "#cfd2d5")
    m.cyl(0.037, 0.022, (0, 0.36, 0.1), "OF_chrome", "#cfd2d5")
    m.tube([(0, 0.358, 0.13), (0, 0.352, 0.2), (0, 0.34, 0.27)], 0.012, "OF_satin", BLACK, smooth=4)
    for x in (-0.012, 0.012):
        m.cyl(0.005, 0.03, (x, 0.335, 0.1), "OF_chrome", "#cfd2d5", seg=12)
    m.tube([(0.145, 0.4, 0.12), (0.15, 0.32, 0.15), (0.14, 0.2, 0.15)], 0.005, "OF_chrome", "#d5d8db", smooth=5)
    m.lathe([(0.0, 0.058), (0.024, 0.058), (0.027, 0.07), (0.037, 0.12), (0.034, 0.12), (0.024, 0.072), (0.0, 0.07)], (0, 0, 0.13), "OF_gloss", "#f2f0ea", seg=28)
    m.cyl(0.031, 0.002, (0, 0.108, 0.13), "OF_gloss", "#3a2010", bevel=0)
    m.torus(0.014, 0.004, (0.042, 0.09, 0.13), "OF_gloss", "#f2f0ea", axis="z", seg=16, ring=8)
    m.lathe([(0.06, 0.55), (0.075, 0.56), (0.095, 0.66), (0.09, 0.665), (0.0, 0.665)], (-0.08, 0, -0.04), "OF_glass", "#b9a48e", seg=28)
    m.cyl(0.082, 0.07, (-0.08, 0.6, -0.04), "OF_satin", "#3b2314", r2=0.088)
    for k in range(4):
        m.lathe([(0.026, 0), (0.036, 0.05), (0.033, 0.05), (0.0, 0.01)], (0.05 + 0.075 * (k % 2), 0.55, -0.1 + 0.08 * (k // 2)), "OF_gloss", "#f2f0ea", seg=20)


@model("props")
def filing_cabinet(m) -> None:
    m.box((0.5, 1.28, 0.6), (0, 0.66, 0), "OF_satin", "#8e949b", r=0.008, seg=3)
    m.box((0.47, 0.03, 0.56), (0, 0.015, 0), "OF_matte", BLACK, r=0.003)
    for k in range(4):
        y = 0.185 + 0.312 * k
        m.box((0.462, 0.3, 0.018), (0, y, 0.302), "OF_satin", "#9aa0a7", r=0.005)
        m.box((0.13, 0.04, 0.006), (0, y + 0.03, 0.312), "OF_matte", "#23252a", r=0.004)
        m.side([(0, 0.0), (0.022, 0.0), (0.026, -0.026), (0.02, -0.026), (0.016, -0.006), (0, -0.006)], 0.13, (0, y + 0.05, 0.31), mat="OF_chrome", color="#d2d5d8", r=0.001)
        m.box((0.09, 0.036, 0.004), (0, y + 0.092, 0.3125), "OF_chrome", "#c4c7ca", r=0.002)
        m.box((0.078, 0.025, 0.002), (0, y + 0.092, 0.315), "OF_matte", "#efeadb", r=0.0)
    m.cyl(0.009, 0.008, (0.19, 1.25, 0.312), "OF_chrome", "#c4c7ca", axis="z")
    m.box((0.32, 0.055, 0.24), (-0.05, 1.33, 0.05), "OF_cardboard", "#c08a52", rot=(0, 8, 0), r=0.003)
    for k in range(5):
        m.box((0.23, 0.007, 0.31), (-0.03, 1.362 + 0.007 * k, -0.02), "OF_matte", ("#efece2", "#d9b45a")[k % 2], rot=(0, 90 + 5 * k, 0), r=0.0)


@model("props")
def trash_bin(m) -> None:
    ring = 36
    for k in range(ring):
        a = 2 * math.pi * k / ring
        for turn in (-1, 1):
            b = a + turn * 0.5
            m.tube([(0.115 * math.cos(a), 0.01, 0.115 * math.sin(a)), (0.137 * math.cos((a + b) / 2), 0.21, 0.137 * math.sin((a + b) / 2)),
                    (0.158 * math.cos(b), 0.42, 0.158 * math.sin(b))], 0.0016, "OF_metal", "#3a3d42", seg=3, smooth=2)
    m.torus(0.16, 0.006, (0, 0.425, 0), "OF_metal", "#3a3d42", seg=48)
    m.torus(0.116, 0.005, (0, 0.008, 0), "OF_metal", "#3a3d42", seg=40)
    m.cyl(0.114, 0.004, (0, 0.007, 0), "OF_metal", "#3a3d42", bevel=0)

    def crumple(p):
        n = 1 + 0.16 * math.sin(p.x * 23 + p.y * 17) * math.sin(p.z * 19 + p.y * 11) + 0.1 * math.sin(p.x * 41 - p.z * 37)
        return p * n
    for k in range(11):
        a = k * 2.399
        r = 0.075 * (k % 4) / 3
        m.ball(0.045 + 0.008 * (k % 3), (r * math.cos(a), 0.07 + 0.036 * k, r * math.sin(a)), "OF_matte", ("#ece9e0", "#dfe4e8", "#e9dca8")[k % 3],
               rot=(40 * k, 25 * k, 0), seg=14, deform=crumple)


@model("props")
def printer(m) -> None:
    m.box((0.5, 0.2, 0.42), (0, 0.13, 0), "OF_satin", "#dddcd6", r=0.018, seg=4)
    m.box((0.46, 0.025, 0.4), (0, 0.0125, 0), "OF_matte", BLACK, r=0.003)
    m.box((0.48, 0.12, 0.4), (0, 0.295, -0.01), "OF_satin", "#e6e5df", r=0.022, seg=4)
    m.box((0.5, 0.035, 0.42), (0, 0.375, -0.005), "OF_satin", "#3b3e43", r=0.014, seg=3)
    m.box((0.36, 0.05, 0.02), (0, 0.235, 0.198), "OF_matte", "#0e0f10", r=0.004)
    m.box((0.3, 0.008, 0.17), (0, 0.226, 0.25), "OF_satin", "#c8c7c1", r=0.003, rot=(6, 0, 0))
    for k in range(3):
        m.box((0.21, 0.0012, 0.2), (0.004 * k, 0.235 + 0.002 * k, 0.225), "OF_matte", "#f6f5f0", rot=(6, 3 * k - 3, 0), r=0.0)
    for k in range(6):
        m.box((0.14 - 0.02 * (k % 3), 0.0004, 0.005), (0.0, 0.24 - 0.0015 * k, 0.21 + 0.016 * k), "OF_matte", "#55585e", rot=(6, 3, 0), r=0.0)
    m.box((0.46, 0.075, 0.008), (0, 0.085, 0.21), "OF_satin", "#cfcec8", r=0.004)
    m.box((0.12, 0.014, 0.008), (0, 0.095, 0.215), "OF_matte", "#77787a", r=0.004)
    m.box((0.2, 0.006, 0.09), (0.1, 0.3955, 0.14), "OF_gloss", "#0f1114", r=0.004)
    m.box((0.08, 0.001, 0.045), (0.06, 0.399, 0.14), "OF_glow", "#4aa8d8", r=0.0)
    for k in range(4):
        m.cyl(0.007, 0.004, (0.125 + 0.02 * k, 0.399, 0.14), "OF_satin", ("#d8483e", "#d5d7d9", "#d5d7d9", "#45b06a")[k], seg=14)
    m.led((0.21, 0.35, 0.201), "#ff4a3d", 0.008)


@model("props")
def box_pile(m) -> None:
    m.scan("cardboard_box_01", (0, 0, 0), size=(0.6, 0.45, 0.5), tris=1600)
    m.scan("cardboard_box_01", (0.05, 0.445, 0), rot=(0, 102, 0), size=(0.45, 0.4, 0.5), tris=1400)
    m.scan("cardboard_box_01", (-0.02, 0.835, 0), rot=(0, 172, 0), size=(0.45, 0.35, 0.4), tris=1200)


@model("props")
def big_screen(m) -> None:
    m.grounded = False
    m.box((3.2, 1.8, 0.05), (0, 2.0, 0.0), "OF_satin", "#121316", r=0.012, seg=3)
    m.box((2.2, 1.1, 0.05), (0, 1.95, -0.035), "OF_satin", "#1a1c20", r=0.02)
    m.box((3.14, 1.72, 0.002), (0, 2.01, 0.026), "Paint_glow", "#3a3a3a", r=0.0)
    face = 0.0285
    m.box((3.14, 0.13, 0.001), (0, 2.805, face), "Paint_glow", "#8a8a8a", r=0.0)
    for k in range(4):
        x = -1.17 + 0.78 * k
        m.box((0.7, 0.36, 0.001), (x, 2.5, face), "Paint_glow", "#6a6a6a", r=0.0)
        m.box((0.3 + 0.08 * (k % 3), 0.07, 0.001), (x - 0.12, 2.56, face + 0.001), "Paint_glow", "#ffffff", r=0.0)
        m.box((0.4, 0.025, 0.001), (x - 0.07, 2.43, face + 0.001), "Paint_glow", "#a8a8a8", r=0.0)
    m.box((1.85, 0.98, 0.001), (-0.57, 1.76, face), "Paint_glow", "#565656", r=0.0)
    m.box((1.05, 0.98, 0.001), (0.98, 1.76, face), "Paint_glow", "#565656", r=0.0)
    for k in range(5):
        m.box((1.75, 0.004, 0.0005), (-0.57, 1.36 + 0.2 * k, face + 0.0008), "Paint_glow", "#7c7c7c", r=0.0)
    curve = [(-1.42 + 0.19 * k, 1.42 + 0.72 * (k / 9) ** 1.6 + 0.05 * math.sin(k * 2.1), face + 0.002) for k in range(10)]
    m.tube(curve, 0.011, "Paint_glow", "#ffffff", seg=5, smooth=4)
    for k in range(7):
        h = 0.18 + 0.62 * abs(math.sin(k * 0.9 + 0.5))
        m.box((0.09, h, 0.001), (0.56 + 0.14 * k, 1.32 + h / 2, face + 0.001), "Paint_glow", "#dcdcdc", r=0.0)
    m.led((1.52, 1.12, 0.027), "#ff4a3d", 0.012)


@model("props")
def ceiling_lamp(m) -> None:
    m.grounded = False
    m.box((1.24, 0.05, 0.33), (0, 0.012, 0), "OF_satin", "#dfe1e2", r=0.006)
    m.box((1.16, 0.004, 0.25), (0, -0.0145, 0), "OF_glow", "#fffaf0", r=0.0)
    for x in (-0.5, 0.5):
        m.tube([(x, 0.03, 0), (x, 0.5, 0)], 0.0025, "OF_metal", GREY, seg=6)
        m.cyl(0.02, 0.012, (x, 0.04, 0), "OF_chrome", "#cfd2d5")


@model("props")
def neon_bar(m) -> None:
    m.grounded = False
    m.box((1.52, 0.03, 0.02), (0, 0, -0.022), "OF_satin", "#1b1c1f", r=0.004)
    m.cyl(0.013, 1.42, (0, 0, 0.008), "Paint_glow", "#ffffff", axis="x", seg=16)
    for x in (-0.72, 0.72):
        m.cyl(0.018, 0.05, (x, 0, 0.008), "OF_satin", "#2a2c30", axis="x")
        m.box((0.02, 0.03, 0.03), (x, 0, -0.008), "OF_satin", "#2a2c30", r=0.003)


@model("props")
def rug(m) -> None:
    m.box((2.4, 0.011, 1.6), (0, 0.0055, 0), "Paint_fabric", "#e6e6e6", r=0.004)
    m.box((2.2, 0.002, 1.4), (0, 0.0115, 0), "Paint_fabric", "#8f8f8f", r=0.0)
    m.box((2.1, 0.002, 1.3), (0, 0.0125, 0), "Paint_fabric", "#f0f0f0", r=0.0)
    for k in range(7):
        m.box((0.2, 0.002, 0.2), (-0.84 + 0.28 * k, 0.0135, 0), "Paint_fabric", "#a5a5a5" if k % 2 else "#c4c4c4", rot=(0, 45, 0), r=0.0)
        for z in (-0.42, 0.42):
            m.box((0.1, 0.002, 0.1), (-0.84 + 0.28 * k, 0.0135, z), "Paint_fabric", "#b0b0b0", rot=(0, 45, 0), r=0.0)
    for side in (-1, 1):
        for k in range(54):
            m.box((0.05, 0.003, 0.009), (side * 1.222, 0.003, -0.782 + 0.0295 * k), "Paint_fabric", "#d8d8d8",
                  rot=(0, m.random.uniform(-14, 14), 0), r=0.0)


@model("props")
def marble_desk(m) -> None:
    m.box((2.9, 1.02, 0.7), (0, 0.55, -0.02), "OF_marble", r=0.006)
    m.box((3.1, 0.05, 0.9), (0, 1.135, 0), "OF_marble", "#f4efe8", r=0.008, seg=3)
    m.box((2.8, 0.06, 0.64), (0, 0.03, -0.02), "OF_satin", BLACK, r=0.004)
    for y in (0.085, 1.095):
        m.box((2.92, 0.018, 0.72), (0, y, -0.02), "OF_brass", "#d8b46a", r=0.003)
    for k in range(22):
        m.box((0.045, 0.94, 0.03), (-1.3 + 0.124 * k, 0.59, 0.335), "OF_oak", "#8a6a4c", r=0.01, grain="y")
    m.box((0.9, 0.34, 0.02), (0, 0.62, 0.362), "OF_brass", "#d8b46a", r=0.006)
    m.text("OVERFIT INC.", 0.115, (0, 0.62, 0.373), "OF_satin", "#1a1b1e", depth=0.003)
    m.box((1.1, 0.012, 0.004), (0, 1.075, 0.4), "OF_glow", "#ffdca8", r=0.0)


@model("props")
def trophy_shelf(m) -> None:
    m.grounded = False
    m.box((1.2, 0.032, 0.28), (0, 1.2, 0), "OF_oak", "#9a7450", r=0.004)
    for x in (-0.45, 0.45):
        m.side([(-0.14, 0.0), (0.09, 0.0), (0.09, -0.02), (-0.12, -0.15), (-0.14, -0.15)], 0.02, (x, 1.184, 0), mat="OF_brass", color="#b8954f", r=0.003)
    for k, x in enumerate((-0.4, 0.0, 0.4)):
        grow = (0.86, 1.1, 0.8)[k]
        tone = ("#cfd3d8", "#e2b64c", "#c07a48")[k]
        with m.push((x, 1.216, 0), scale=grow):
            m.box((0.12, 0.05, 0.12), (0, 0.025, 0), "OF_marble", "#3a3b3f", r=0.004)
            m.box((0.07, 0.022, 0.003), (0, 0.025, 0.0605), "OF_brass", tone, r=0.001)
            m.lathe([(0.0, 0.05), (0.038, 0.05), (0.036, 0.058), (0.014, 0.075), (0.009, 0.1), (0.016, 0.115), (0.01, 0.13), (0.03, 0.15), (0.062, 0.19),
                     (0.074, 0.25), (0.077, 0.29), (0.073, 0.29), (0.058, 0.2), (0.0, 0.16)], mat="OF_brass", color=tone, seg=36)
            for side in (-1, 1):
                m.tube([(side * 0.068, 0.27, 0), (side * 0.115, 0.28, 0), (side * 0.115, 0.22, 0), (side * 0.05, 0.175, 0)], 0.005, "OF_brass", tone, smooth=6)
            star = []
            for s in range(10):
                a = math.pi / 2 + s * math.pi / 5
                rr = 0.026 if s % 2 == 0 else 0.011
                star.append((rr * math.cos(a), rr * math.sin(a)))
            m.extrude(star, 0.008, (0, 0.24, 0.074), "OF_brass", shade(tone, 1.1), r=0.002, rot=(-8, 0, 0))


@model("props")
def wall_ledge(m) -> None:
    m.grounded = False
    m.box((3.2, 0.042, 0.42), (0, 1.064, 0), "OF_oak", "#a67a52", r=0.006)
    for x in (-1.3, 0.0, 1.3):
        m.box((0.035, 0.26, 0.012), (x, 0.913, -0.2), "OF_satin", "#26282b", r=0.002)
        m.box((0.035, 0.012, 0.34), (x, 1.037, -0.035), "OF_satin", "#26282b", r=0.002)
        m.tube([(x, 0.82, -0.19), (x, 1.03, 0.1)], 0.009, "OF_satin", "#26282b", seg=8)
        m.screws([(x, 0.82, -0.192), (x, 1.0, -0.192)], 0.006)
