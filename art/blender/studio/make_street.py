"""Rue : véhicules, mobilier urbain, toits et comptoirs."""

from __future__ import annotations

import math

import kit  # noqa: F401  (charge bpy avant mathutils)
from mathutils import Vector, noise

from kit import shade
from registry import model
from vehicles import car, wheel

BLACK = "#17181a"
DARK = "#2a2c30"
STEEL = "#a9aeb4"
GALVA = "#9aa0a5"


@model("street", "wheel")
def street_wheel(m) -> None:
    m.grounded = False
    wheel(m)


@model("street")
def car_body(m) -> None:
    car(m, 3.7, 1.2, sedan=False, wheels=False, plate="AI-404-FR")


@model("street")
def parked_car(m) -> None:
    car(m, 4.1, 1.3, sedan=True, wheels=True, plate="GP-042-RU")


@model("street")
def food_truck(m) -> None:
    cream = "#eeeae0"
    # Cellule cuisine : planchers et parois séparés, le comptoir est une vraie ouverture.
    m.box((2.24, 0.12, 4.0), (0, 0.62, -0.72), "OF_satin", "#8f9499", r=0.01)
    m.box((2.3, 0.1, 4.06), (0, 2.86, -0.72), "OF_satin", cream, r=0.04, seg=4)
    m.box((0.06, 2.2, 4.0), (-1.12, 1.75, -0.72), "OF_satin", cream, r=0.02)
    m.box((2.24, 2.2, 0.06), (0, 1.75, -2.7), "OF_satin", cream, r=0.02)
    m.box((2.24, 2.2, 0.06), (0, 1.75, 1.27), "OF_satin", cream, r=0.0)
    m.box((0.06, 0.62, 4.0), (1.12, 0.96, -0.72), "OF_satin", cream, r=0.012)
    m.box((0.06, 0.4, 4.0), (1.12, 2.63, -0.72), "OF_satin", cream, r=0.012)
    m.box((0.06, 1.2, 0.72), (1.12, 1.85, -2.36), "OF_satin", cream, r=0.0)
    m.box((0.06, 1.2, 0.86), (1.12, 1.85, 0.85), "OF_satin", cream, r=0.0)
    for y, h in ((0.98, 0.16), (2.55, 0.06)):
        for x in (-1.153, 1.153):
            m.box((0.012, h, 4.0), (x, y, -0.72), "Paint_gloss", "#f2f2f2", r=0.003)
        m.box((2.2, h, 0.012), (0, y, -2.733), "Paint_gloss", "#f2f2f2", r=0.003)
    # Cabine : profil de fourgon américain.
    cab = [(1.24, 0.42), (2.62, 0.42), (2.72, 0.6), (2.72, 1.12), (2.62, 1.34), (2.2, 2.42), (2.02, 2.62), (1.24, 2.7)]
    m.side(cab, 2.2, mat="OF_satin", color=cream, r=0.07, seg=4)
    with m.push((0, 1.86, 2.437), (-21.2, 0, 0)):
        m.box((1.98, 0.98, 0.012), (0, 0, 0), "OF_rubber", "#111214", r=0.05, seg=4)
        m.box((1.9, 0.9, 0.012), (0, 0, 0.007), "OF_gloss", "#141c22", r=0.05, seg=4)
        for s in (-1, 1):
            m.tube([(s * 0.5 - 0.35, -0.46, 0.02), (s * 0.5 + 0.12, 0.05, 0.024)], 0.008, "OF_rubber", "#0c0c0d", seg=5)
    for s in (-1, 1):
        m.extrude([(1.45, 1.42), (2.44, 1.42), (2.14, 2.28), (1.45, 2.28)], 0.012, (s * 1.103, 0, 0), "OF_gloss", "#141c22", rot=(0, -90 if s > 0 else -90, 0), r=0.0)
        m.tube([(s * 1.106, 0.55, 1.36), (s * 1.106, 2.4, 1.36), (s * 1.106, 2.4, 2.1), (s * 1.106, 1.36, 2.52), (s * 1.106, 0.95, 2.4), (s * 1.106, 0.55, 2.3)], 0.005, "OF_matte", "#0a0a0b", seg=4, closed=True)
        m.box((0.02, 0.03, 0.16), (s * 1.112, 1.22, 1.52), "OF_chrome", "#cfd2d5", r=0.006)
        m.tube([(s * 1.1, 1.62, 2.4), (s * 1.3, 1.66, 2.46)], 0.012, "OF_rubber", BLACK)
        m.box((0.05, 0.34, 0.2), (s * 1.31, 1.62, 2.46), "OF_rubber", BLACK, r=0.025, seg=3)
        m.box((0.004, 0.28, 0.15), (s * 1.31, 1.62, 2.358), "OF_chrome", "#aab4bc", rot=(0, 90, 0), r=0.0)
        m.cyl(0.11, 0.04, (s * 0.8, 0.86, 2.72), "OF_chrome", "#c9cdd1", axis="z", bevel=0.012, seg=28)
        m.cyl(0.088, 0.01, (s * 0.8, 0.86, 2.743), "OF_glow", "#fff4da", axis="z", seg=26)
        m.box((0.12, 0.06, 0.02), (s * 0.8, 0.7, 2.722), "OF_gloss", "#d98a2c", r=0.006)
        m.box((0.1, 0.3, 0.02), (s * 1.0, 1.02, -2.74), "OF_gloss", "#8e1416", r=0.01)
    m.box((1.1, 0.36, 0.02), (0, 0.88, 2.715), "OF_rubber", "#101113", r=0.012)
    for k in range(6):
        m.box((1.06, 0.022, 0.02), (0, 0.745 + 0.054 * k, 2.728), "OF_chrome", "#b9bdc1", r=0.004)
    for z in (2.76, -2.79):
        m.box((2.26, 0.17, 0.1), (0, 0.48, z), "OF_metal", "#b9bdc1", r=0.03, seg=3)
    m.box((0.5, 0.11, 0.01), (0, 0.48, 2.815), "OF_satin", "#f0efe8", r=0.003)
    m.text("KE-BAB-75", 0.068, (0, 0.48, 2.821), "OF_matte", "#121214", depth=0.001)
    for x in (-0.94, 0.94):
        for z in (-1.75, 1.95):
            wheel(m, (x, 0.4, z), r=0.4, w=0.24, rim="#d6d8da", spokes=6)
            s = 1 if x > 0 else -1
            m.tube([(s * 1.14, 0.4 + 0.46 * math.sin(t), z + 0.46 * math.cos(t)) for t in (math.pi * j / 14 for j in range(15))], 0.028, "OF_rubber", "#151617", seg=6)
            m.cyl(0.45, 0.03, (s * 1.125, 0.42, z), "OF_matte", "#0a0a0b", axis="x", seg=30, bevel=0)
    m.box((1.5, 0.3, 4.6), (0, 0.45, -0.1), "OF_matte", "#141517", r=0.02)
    # Intérieur éclairé : plan inox, plaque, étagères, broche.
    m.box((2.1, 0.02, 3.8), (0, 2.79, -0.72), "OF_satin", "#d8dadb", r=0.0)
    m.box((1.4, 0.03, 0.16), (0.1, 2.76, -0.72), "OF_glow", "#ffe6b8", r=0.0)
    m.box((0.5, 0.86, 3.0), (-0.82, 1.1, -0.72), "OF_metal", "#b4b9bd", r=0.01)
    m.box((0.46, 0.05, 1.0), (-0.8, 1.55, -1.3), "OF_satin", "#1a1b1d", r=0.008)
    for k in range(3):
        m.ball((0.12, 0.035, 0.12), (-0.8, 1.59, -1.55 + 0.25 * k), "OF_satin", "#5a3018", seg=14)
    m.box((0.22, 0.02, 2.2), (-0.96, 2.2, -0.8), "OF_metal", "#b4b9bd", r=0.003)
    for k in range(12):
        m.cyl(0.035, 0.14 + 0.05 * (k % 3), (-0.96, 2.28 + 0.025 * (k % 3), -1.75 + 0.17 * k), "OF_satin", ("#b8332f", "#e2b63a", "#3f7a48", "#ece6d2")[k % 4], seg=14)
    m.lathe([(0.03, 1.56), (0.1, 1.58), (0.15, 1.85), (0.17, 2.05), (0.11, 2.12), (0.02, 2.13)], (-0.75, 0, 0.12), "OF_satin", "#8a4a26", seg=20, wave=lambda a, y: 1 + 0.05 * math.sin(a * 7 + y * 40))
    m.box((0.14, 0.05, 0.1), (0.98, 1.3, -1.6), "OF_satin", "#c8332e", r=0.01)
    for k, tone in enumerate(("#c8332e", "#e2b63a", "#f0ece0")):
        m.lathe([(0.0, 0.0), (0.034, 0.002), (0.034, 0.13), (0.024, 0.15), (0.008, 0.2), (0, 0.2)], (1.22, 1.32, -0.05 + 0.09 * k), "OF_satin", tone, seg=16)
    m.box((0.34, 0.035, 2.5), (1.27, 1.3, -0.78), "OF_metal", "#b9bdc1", r=0.008)
    for z in (-1.8, 0.25):
        m.tube([(1.15, 1.02, z), (1.4, 1.28, z)], 0.012, "OF_metal", "#8f9499", seg=8)
    m.box((0.02, 0.62, 0.8), (1.155, 1.85, 0.86), "OF_matte", "#22252a", r=0.0)
    for k, line in enumerate(("KEBAB  8", "TACOS  9", "TOKEN  0,02")):
        m.text(line, 0.085, (1.167, 2.03 - 0.16 * k, 0.86), "OF_matte", "#f0ead8" if k < 2 else "#e2b63a", rot=(0, 90, 0), depth=0.001)
    # Auvent rayé, bombé, avec lambrequin.
    count = 11
    for k in range(count):
        z = -2.05 + 2.55 * (k + 0.5) / count
        w = 2.55 / count
        mat, tone = ("Paint_fabric", "#f4f4f4") if k % 2 == 0 else ("OF_fabric", "#f3efe4")
        rows = []
        for x, y in ((1.15, 2.56), (1.4, 2.5), (1.65, 2.4), (1.88, 2.27), (1.92, 2.12)):
            rows.append([(x, y, z - w / 2), (x, y, z + w / 2), (x - 0.004, y - 0.012, z + w / 2), (x - 0.004, y - 0.012, z - w / 2)])
        m.loft(rows, mat=mat, color=tone, sharp=50)
        m.cyl(w / 2, 0.012, (1.914, 2.122, z), mat, tone, axis="x", seg=16, bevel=0)
    for z in (-2.05, 0.5):
        m.tube([(1.16, 1.95, z), (1.88, 2.26, z)], 0.011, "OF_metal", "#8f9499", seg=8)
    # Enseigne de toit, extracteur, guirlande.
    m.box((0.1, 0.42, 2.2), (0.86, 3.12, -0.7), "Paint_gloss", "#f2f2f2", r=0.03, seg=3)
    m.text("CHEZ TOKEN", 0.27, (0.913, 3.12, -0.7), "OF_glow", "#fff2c8", rot=(0, 90, 0), depth=0.006)
    for z in (-1.5, 0.1):
        m.box((0.05, 0.12, 0.05), (0.86, 2.9, z), "OF_metal", GALVA, r=0.004)
    m.cyl(0.16, 0.16, (-0.5, 2.98, -1.9), "OF_metal", GALVA, seg=24)
    m.lathe([(0.0, 0.18), (0.24, 0.1), (0.24, 0.07), (0.0, 0.07)][::-1], (-0.5, 3.0, -1.9), "OF_metal", GALVA, seg=24)
    m.box((0.7, 0.2, 0.9), (-0.45, 3.0, -0.4), "OF_satin", "#d6d8d8", r=0.02)
    m.vents(0.6, 0.12, (-0.45, 3.0, 0.051), 7)
    for k in range(15):
        z = -2.0 + 0.175 * k
        m.ball(0.02, (1.9, 2.05 - 0.035 * math.sin(k * 1.57) ** 2, z), "OF_glow", ("#ffd98a", "#ff9a7a", "#a9e6c0")[k % 3], seg=8)


@model("street")
def scooter(m) -> None:
    m.side([(-0.42, 0.1), (0.3, 0.1), (0.42, 0.15), (0.44, 0.19), (0.36, 0.17), (0.28, 0.145), (-0.4, 0.145), (-0.46, 0.19), (-0.48, 0.17)], 0.135, mat="OF_metal", color="#2c2f34", r=0.012, seg=2)
    m.box((0.12, 0.004, 0.6), (0, 0.147, -0.06), "OF_rubber", "#141416", r=0.0)
    for k in range(9):
        m.box((0.11, 0.003, 0.012), (0, 0.15, -0.32 + 0.065 * k), "OF_rubber", "#26272a", r=0.0)
    m.box((0.002, 0.03, 0.5), (0.0705, 0.123, -0.05), "Paint_gloss", "#ffffff", r=0.0)
    m.box((0.002, 0.03, 0.5), (-0.0705, 0.123, -0.05), "Paint_gloss", "#ffffff", r=0.0)
    for z in (-0.47, 0.47):
        m.torus(0.079, 0.026, (0, 0.105, z), "OF_rubber", "#161618", axis="x", seg=32, ring=12)
        m.cyl(0.062, 0.05, (0, 0.105, z), "OF_metal", "#6f7479", axis="x", seg=24, bevel=0.005)
        m.cyl(0.02, 0.075, (0, 0.105, z), "OF_satin", BLACK, axis="x", seg=16)
    for x in (-0.034, 0.034):
        m.tube([(x, 0.105, 0.47), (x, 0.24, 0.45)], 0.011, "OF_metal", "#2c2f34", seg=8)
    m.side([(-0.57, 0.12), (-0.55, 0.2), (-0.47, 0.235), (-0.38, 0.2), (-0.38, 0.19), (-0.47, 0.222), (-0.54, 0.19), (-0.56, 0.12)], 0.06, mat="Paint_gloss", color="#ffffff", r=0.0)
    m.side([(0.34, 0.24), (0.42, 0.235), (0.5, 0.22), (0.55, 0.15), (0.56, 0.155), (0.51, 0.235), (0.42, 0.25), (0.34, 0.255)], 0.06, mat="OF_satin", color=BLACK, r=0.0)
    m.tube([(0, 0.22, 0.455), (0, 0.32, 0.435), (0, 1.09, 0.31)], 0.021, "OF_metal", "#2c2f34", seg=16)
    m.cyl(0.03, 0.07, (0, 0.29, 0.441), "Paint_gloss", "#ffffff", rot=(-9, 0, 0), seg=18, bevel=0.006)
    m.box((0.026, 0.05, 0.03), (0, 0.36, 0.41), "OF_satin", BLACK, r=0.008)
    m.tube([(-0.24, 1.1, 0.285), (-0.12, 1.1, 0.305), (0.12, 1.1, 0.305), (0.24, 1.1, 0.285)], 0.013, "OF_metal", "#2c2f34", seg=12)
    for s in (-1, 1):
        m.tube([(s * 0.14, 1.1, 0.302), (s * 0.248, 1.1, 0.283)], 0.018, "OF_rubber", "#141416", seg=14)
        m.tube([(s * 0.12, 1.09, 0.33), (s * 0.2, 1.08, 0.335), (s * 0.235, 1.078, 0.325)], 0.0045, "OF_chrome", "#c4c8cc", seg=6)
    m.box((0.07, 0.03, 0.06), (0, 1.115, 0.3), "OF_satin", BLACK, r=0.012, seg=3)
    m.box((0.045, 0.002, 0.03), (0, 1.131, 0.298), "OF_glow", "#7de8ff", r=0.0)
    m.cyl(0.024, 0.045, (0, 1.045, 0.35), "OF_satin", BLACK, axis="z", seg=20)
    m.cyl(0.019, 0.004, (0, 1.045, 0.3735), "OF_glow", "#f6fbff", axis="z", seg=18, bevel=0)
    m.tube([(0.06, 1.09, 0.32), (0.05, 0.9, 0.37), (0.02, 0.6, 0.41), (0.03, 0.34, 0.455)], 0.004, "OF_rubber", "#101012", seg=5, smooth=5)
    m.box((0.05, 0.02, 0.012), (0, 0.19, -0.545), "OF_glow", "#c01c1c", r=0.004)
    m.tube([(0.05, 0.13, -0.1), (0.13, 0.05, -0.16), (0.15, 0.006, -0.17)], 0.007, "OF_metal", "#6f7479", seg=8)


@model("street")
def traffic_light(m) -> None:
    pole = "#3c4247"
    m.lathe([(0, 0), (0.15, 0), (0.15, 0.03), (0.095, 0.05), (0.09, 0.34), (0.065, 0.4), (0.058, 0.44), (0, 0.44)], mat="OF_satin", color=pole, seg=28)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        m.cyl(0.013, 0.02, (0.122 * math.cos(a), 0.038, 0.122 * math.sin(a)), "OF_metal", GALVA, seg=6)
    m.lathe([(0.055, 0.4), (0.045, 2.0), (0.042, 3.36), (0.0, 3.385)], mat="OF_satin", color=pole, seg=24)
    m.box((0.07, 0.24, 0.008), (0, 0.22, 0.092), "OF_satin", shade(pole, 0.8), r=0.004)
    # Caisson principal, trois feux à visière et plaque de contraste.
    m.box((0.4, 1.02, 0.012), (0, 2.88, 0.07), "OF_satin", "#0f1011", r=0.05, seg=4)
    m.box((0.27, 0.92, 0.17), (0, 2.88, 0.15), "OF_satin", "#1a1c1d", r=0.035, seg=4)
    for y in (2.55, 3.2):
        m.box((0.05, 0.05, 0.12), (0, y, 0.04), "OF_metal", GALVA, r=0.006)
    for y, tone, lit in ((3.18, "#ff3a2c", 0.24), (2.88, "#ffb02a", 0.24), (2.58, "#3cf08a", 1.0)):
        m.torus(0.108, 0.01, (0, y, 0.238), "OF_satin", "#0c0d0d", axis="z", seg=32, ring=8)
        m.lathe([(0, 0.035), (0.05, 0.03), (0.085, 0.016), (0.1, 0)][::-1], (0, y, 0.232), "OF_glow", shade(tone, 0.62 * lit), seg=28, rot=(90, 0, 0), sharp=180)
        for ring, count in ((0.028, 6), (0.056, 12), (0.082, 18)):
            for k in range(count):
                a = 2 * math.pi * k / count
                m.tile(0.013, 0.013, (ring * math.cos(a), y + ring * math.sin(a), 0.268 - ring * ring * 3.0), "OF_glow", shade(tone, lit))
        rows = []
        for depth, drop in ((0.0, 0.0), (0.09, 0.4), (0.17, 0.9)):
            outer = [(0.117 * math.cos(a), y + 0.117 * math.sin(a), 0.232 + depth) for a in (math.radians(-25 + drop * 40 + (230 - drop * 80) * j / 18) for j in range(19))]
            inner = [((x * 0.945), y + (yy - y) * 0.945, z) for x, yy, z in reversed(outer)]
            rows.append(outer + inner)
        m.loft(rows, mat="OF_satin", color="#131415", sharp=50)
    m.box((0.18, 0.36, 0.12), (0.0, 1.98, 0.1), "OF_satin", "#1a1c1d", r=0.025, seg=3)
    for y, tone in ((2.06, "#7a1812"), (1.9, "#4dffa0")):
        m.box((0.12, 0.12, 0.004), (0, y, 0.161), "OF_matte", "#060707", r=0.01)
        m.ball(0.013, (0, y + 0.036, 0.163), "OF_glow", tone, seg=10)
        m.box((0.03, 0.04, 0.003), (0, y + 0.003, 0.164), "OF_glow", tone, r=0.004, seg=1)
        for s in (-1, 1):
            m.box((0.01, 0.045, 0.003), (s * 0.013 * (1.4 if y < 2 else 0.6), y - 0.036, 0.164), "OF_glow", tone, rot=(0, 0, s * (18 if y < 2 else 0)), r=0.0)
    m.box((0.1, 0.2, 0.07), (0, 1.08, 0.075), "OF_satin", "#c99a1e", r=0.014, seg=3)
    m.cyl(0.027, 0.018, (0, 1.06, 0.114), "OF_chrome", "#c4c8cc", axis="z", seg=20)
    m.text("APPUYEZ", 0.017, (0, 1.135, 0.111), "OF_matte", "#17181a", depth=0.0005)
    m.text("(placebo)", 0.013, (0, 1.012, 0.111), "OF_matte", "#17181a", depth=0.0005)


@model("street")
def bus_stop(m) -> None:
    frame = "#33383d"
    m.box((3.7, 0.07, 1.55), (0, 2.46, 0), "OF_satin", frame, r=0.02, seg=3)
    m.box((3.62, 0.006, 1.47), (0, 2.422, 0), "OF_satin", "#c9cccd", r=0.0)
    m.box((3.3, 0.012, 0.06), (0, 2.415, 0.2), "OF_glow", "#eaf4ff", r=0.0)
    for x in (-1.75, 1.75):
        for z in (-0.68, 0.62):
            m.box((0.07, 2.44, 0.07), (x, 1.22, z), "OF_satin", frame, r=0.008)
            m.box((0.16, 0.012, 0.16), (x, 0.006, z), "OF_metal", GALVA, r=0.002)
            m.screws([(x + 0.055, 0.03, z + 0.055)], 0.008, axis="y")
    # Trois panneaux de verre au fond, un sur le côté, tenus par des clips.
    for k in range(3):
        x = -1.15 + 1.15 * k
        m.box((1.1, 1.95, 0.01), (x, 1.3, -0.68), "OF_glass", "#cfe2e6", r=0.0)
        m.box((1.06, 0.012, 0.002), (x, 1.5, -0.673), "OF_satin", "#e8ecec", r=0.0)
        m.box((1.06, 0.012, 0.002), (x, 1.44, -0.673), "OF_satin", "#e8ecec", r=0.0)
        for sx in (-0.4, 0.4):
            for y in (0.34, 2.25):
                m.box((0.05, 0.06, 0.03), (x + sx, y, -0.68), "OF_metal", GALVA, r=0.006)
    m.box((0.01, 1.95, 1.18), (-1.75, 1.3, -0.03), "OF_glass", "#cfe2e6", r=0.0)
    m.box((3.5, 0.05, 0.05), (0, 0.3, -0.68), "OF_satin", frame, r=0.006)
    for k in range(4):
        m.box((2.0, 0.028, 0.085), (-0.35, 0.47, -0.52 + 0.1 * k), "OF_oak", "#a67a52", r=0.007)
    for x in (-1.15, 0.45):
        m.box((0.05, 0.44, 0.34), (x, 0.23, -0.37), "OF_satin", frame, r=0.01)
    # Plan de la ligne, caisson lumineux publicitaire, drapeau d'arrêt.
    m.box((0.6, 0.82, 0.02), (-1.15, 1.6, -0.655), "OF_satin", "#e9eae6", r=0.006)
    m.text("LIGNE 42", 0.075, (-1.15, 1.91, -0.643), "OF_matte", "#1f3f9a", depth=0.0005)
    m.tube([(-1.32, 1.78, -0.643), (-1.32, 1.5, -0.643), (-1.0, 1.42, -0.643), (-1.0, 1.26, -0.643)], 0.007, "OF_matte", "#c8332e", seg=4)
    for x, y in ((-1.32, 1.76), (-1.32, 1.64), (-1.32, 1.52), (-1.1, 1.445), (-1.0, 1.3)):
        m.cyl(0.015, 0.003, (x, y, -0.638), "OF_matte", "#f4f4f0", axis="z", seg=14, bevel=0)
    with m.push((1.93, 0, 0)):
        m.box((0.16, 2.0, 1.3), (0, 1.2, 0), "OF_satin", frame, r=0.02, seg=3)
        m.box((0.12, 0.24, 0.9), (0, 0.12, 0), "OF_satin", "#1d2023", r=0.01)
        for s in (-1, 1):
            m.box((0.004, 1.82, 1.14), (s * 0.081, 1.22, 0), "StreetPoster", "#ffffff", r=0.0)
            for z in (-0.6, 0.6):
                m.box((0.012, 1.9, 0.05), (s * 0.084, 1.22, z), "OF_metal", GALVA, r=0.003)
            for y in (0.29, 2.15):
                m.box((0.012, 0.05, 1.2), (s * 0.084, y, 0), "OF_metal", GALVA, r=0.003)
    m.box((0.6, 0.3, 0.03), (-1.55, 2.32, 0.8 - 0.02), "Paint_gloss", "#ffffff", r=0.01)
    m.text("BUS", 0.15, (-1.55, 2.32, 0.797), "OF_satin", "#f6f6f2", depth=0.001)
    # Un gobelet oublié sur le banc.
    m.cyl(0.03, 0.1, (0.3, 0.535, -0.3), "OF_matte", "#efece2", r2=0.038, seg=18)
    m.cyl(0.0385, 0.012, (0.3, 0.588, -0.3), "OF_satin", "#2a1a12", seg=18)


@model("street")
def mailbox(m) -> None:
    """Boîte jaune sur pied : caisse à toit arrondi, deux fentes, volet et horaires."""
    yellow = "#d9a81c"
    m.lathe([(0, 0), (0.12, 0), (0.12, 0.014), (0.045, 0.022), (0.04, 0.75), (0, 0.75)], mat="OF_satin", color="#33373b", seg=26)
    outline = [(-0.23, 0.0), (0.23, 0.0), (0.23, 0.56)]
    outline += [(0.23 * math.cos(a), 0.56 + 0.09 * math.sin(a)) for a in (math.pi * k / 14 for k in range(1, 14))]
    outline += [(-0.23, 0.56)]
    m.extrude(outline, 0.32, (0, 0.72, 0), "OF_gloss", yellow, r=0.014, seg=3)
    m.extrude([(x * 1.05, y + (0.012 if y > 0.5 else 0)) for x, y in outline if y >= 0.56], 0.37, (0, 0.72, 0.0), "OF_gloss", shade(yellow, 1.03), r=0.008)
    for x, label in ((-0.11, "VILLE"), (0.11, "MARS")):
        m.box((0.175, 0.03, 0.012), (x, 1.2, 0.163), "OF_matte", "#0c0c0d", r=0.006)
        m.box((0.18, 0.008, 0.03), (x, 1.222, 0.172), "OF_metal", GALVA, rot=(20, 0, 0), r=0.002)
        m.text(label, 0.026, (x, 1.165, 0.162), "OF_matte", "#1f3f9a", depth=0.0006)
    m.box((0.38, 0.28, 0.008), (0, 0.93, 0.162), "OF_gloss", shade(yellow, 0.97), r=0.006)
    m.box((0.2, 0.15, 0.003), (-0.05, 0.95, 0.1675), "OF_matte", "#f0eee6", r=0.0)
    m.text("LEVEE : 16 H", 0.021, (-0.05, 0.995, 0.17), "OF_matte", "#1f3f9a", depth=0.0004)
    m.text("(ou demain)", 0.017, (-0.05, 0.965, 0.17), "OF_matte", "#3a3a3a", depth=0.0004)
    m.cyl(0.013, 0.008, (0.13, 0.93, 0.168), "OF_chrome", "#c4c8cc", axis="z", seg=16)
    m.text("LA POSTE", 0.045, (0, 1.29, 0.1605), "OF_matte", "#1f3f9a", depth=0.0008)
    # L'autocollant du quartier.
    m.box((0.09, 0.09, 0.002), (0.2305, 0.95, 0.03), "OF_satin", "#7b4fd0", rot=(8, 90, 0), r=0.0)


@model("street")
def cone(m) -> None:
    orange = "#d9531e"
    m.box((0.42, 0.028, 0.42), (0, 0.022, 0), "OF_rubber", "#1c1c1e", r=0.012, seg=2)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((0.08, 0.02, 0.08), (sx * 0.15, 0.01, sz * 0.15), "OF_rubber", "#1c1c1e", r=0.004)
    cut = [(0.145, 0.034), (0.138, 0.06), (0.112, 0.22), (0.0915, 0.35), (0.08, 0.42), (0.0595, 0.55), (0.036, 0.69), (0.028, 0.7), (0.022, 0.692)]
    m.lathe([(0.16, 0.034), (0.145, 0.04)] + cut[1:], mat="OF_satin", color=orange, seg=36)
    for low, high in ((2, 3), (4, 5)):
        m.lathe([(cut[low][0] + 0.002, cut[low][1]), (cut[high][0] + 0.002, cut[high][1])], mat="OF_satin", color="#e9ebea", seg=36)


@model("street")
def dumpster(m) -> None:
    green = "#3a6b48"
    body = [(-0.6, 1.08), (-0.47, 0.2), (0.47, 0.2), (0.6, 1.08), (0.57, 1.08), (0.44, 0.23), (-0.44, 0.23), (-0.57, 1.08)]
    m.side(body, 1.74, mat="OF_satin", color=green, r=0.0)
    for x in (-0.88, 0.88):
        m.side([(-0.6, 1.08), (-0.47, 0.2), (0.47, 0.2), (0.6, 1.08)], 0.03, (x, 0, 0), mat="OF_satin", color=green, r=0.004)
        for k in (-0.35, 0.0, 0.35):
            m.box((0.05, 0.74, 0.07), (x * 1.018, 0.66, k), "OF_satin", shade(green, 0.92), r=0.008)
        m.cyl(0.03, 0.14, (x * 1.09, 0.95, 0), "OF_metal", "#7d8387", axis="x", seg=16)
        m.cyl(0.055, 0.02, (x * 1.12, 0.95, 0), "OF_metal", "#7d8387", axis="x", seg=18)
    for s in (-1, 1):
        for x in (-0.72, 0.72) if s > 0 else (-0.6, -0.2, 0.2, 0.6):
            with m.push((x, 0.64, s * 0.545), (s * -8.4, 0, 0)):
                m.box((0.07, 0.8, 0.035), (0, 0, 0), "OF_satin", shade(green, 0.92), r=0.008)
        m.box((1.84, 0.06, 0.08), (0, 1.07, s * 0.6), "OF_satin", shade(green, 0.92), r=0.012)
    for x in (-0.91, 0.91):
        m.box((0.07, 0.06, 1.24), (x, 1.07, 0), "OF_satin", shade(green, 0.92), r=0.012)
    # Couvercles en plastique bombés, l'un entrouvert sur un sac.
    for x, turn in ((-0.455, 0), (0.455, -9)):
        with m.push((x, 1.12, -0.6), (turn, 0, 0)):
            m.grid(0.9, 1.26, lambda u, v: 0.07 * (1 - abs(v) ** 2.5) * (1 - 0.25 * abs(u) ** 4) + (0.008 if abs(u) < 0.62 and abs(v) < 0.75 else 0), (0, 0, 0.63), "OF_rubber", "#26282b", 14, 0.02)
            m.box((0.24, 0.03, 0.04), (0, 0.012, 1.265), "OF_rubber", "#26282b", r=0.01)
    m.cyl(0.018, 1.86, (0, 1.12, -0.62), "OF_metal", "#7d8387", axis="x", seg=12)
    m.scan("trashbag", (0.4, 0.78, 0.1), size=(0, 0.5, 0), tris=700)
    for x in (-0.72, 0.72):
        for z in (-0.36, 0.36):
            m.box((0.1, 0.05, 0.12), (x, 0.185, z), "OF_metal", "#6d7278", r=0.006)
            m.cyl(0.075, 0.045, (x, 0.076, z), "OF_rubber", "#19191b", axis="x", seg=24, bevel=0.01)
            m.cyl(0.035, 0.052, (x, 0.076, z), "OF_metal", "#8d9297", axis="x", seg=16)
            for s in (-1, 1):
                m.box((0.008, 0.13, 0.05), (x + s * 0.034, 0.12, z), "OF_metal", "#6d7278", r=0.0)
    with m.push((0, 0.66, 0.5385), (8.4, 0, 0)):
        m.text("DATASET", 0.17, (0, 0.13, 0.012), "OF_matte", "#e8e6dc", depth=0.0008)
        m.text("NETTOYE", 0.11, (0, -0.03, 0.012), "OF_matte", "#e8e6dc", depth=0.0008)
        m.box((0.5, 0.11, 0.002), (0.0, -0.25, 0.006), "OF_satin", "#c9a02a", r=0.0)


@model("street")
def bin_fire(m) -> None:
    from make_leisure import flames
    m.scan("barrel_03", size=(0.6, 0.88, 0.6), tris=2200)
    m.cyl(0.27, 0.01, (0, 0.89, 0), "OF_glow", "#5a1c08", seg=28, bevel=0)
    for k in range(7):
        a = k * 2.4
        m.box((0.05, 0.05, 0.42), (0.1 * math.cos(a), 0.9 + 0.012 * k, 0.1 * math.sin(a)), "OF_planks", "#4a3626", rot=(-28, 51 * k, 0), r=0.005)
    with m.push((0, 0.86, 0)):
        for k in range(3):
            with m.push(rot=(0, 60 * k, 0)):
                flames(m, (0, 0, 0), 0.2, 0.5)
    for k in range(7):
        a = 2 * math.pi * k / 7
        m.cyl(0.016, 0.005, (0.291 * math.cos(a), 0.24, 0.291 * math.sin(a)), "OF_glow", "#a83a0c", rot=(0, -math.degrees(a), 90), seg=10, bevel=0)


@model("street")
def pigeon(m) -> None:
    grey, slate = "#747b86", "#4c525d"

    def body(p):
        t = p.z + 0.5
        slim = 0.55 + 0.6 * math.sin(math.pi * min(1.0, 0.12 + 0.78 * t)) ** 0.8
        return Vector((p.x * slim, p.y * slim + 0.1 * (t - 0.5), p.z))
    m.ball((0.125, 0.135, 0.27), (0, 0.135, -0.02), "OF_satin", grey, rot=(-20, 0, 0), seg=26, deform=body)
    m.tube([(0, 0.17, 0.07), (0, 0.215, 0.1), (0, 0.25, 0.112)], 0.038, "OF_satin", "#4f6f68", seg=18, smooth=5, r_end=0.024)
    m.ball((0.088, 0.075, 0.085), (0, 0.178, 0.076), "OF_satin", "#5c5570", rot=(-28, 0, 0), seg=20)
    m.ball((0.05, 0.05, 0.062), (0, 0.262, 0.122), "OF_satin", slate, seg=20)
    m.tube([(0, 0.258, 0.148), (0, 0.253, 0.168), (0, 0.246, 0.176)], 0.0068, "OF_satin", "#3a3a3e", seg=10, smooth=3, r_end=0.002)
    m.ball((0.012, 0.009, 0.013), (0, 0.264, 0.152), "OF_satin", "#e6e2dc", seg=10)
    for s in (-1, 1):
        m.ball(0.0046, (s * 0.0222, 0.268, 0.132), "OF_gloss", "#d9662a", seg=12)
        m.ball(0.003, (s * 0.0255, 0.2683, 0.1325), "OF_gloss", "#0b0b0c", seg=8)
        with m.push((s * 0.052, 0.142, -0.045), (-17, s * 7, s * 10)):
            m.ball((0.02, 0.092, 0.2), (0, 0, 0), "OF_satin", "#868d98", seg=20)
            for z, h in ((-0.03, 0.07), (-0.062, 0.052)):
                m.ball((0.0225, h, 0.014), (s * 0.0006, 0.0, z), "OF_satin", "#2a2d33", seg=12)
            m.ball((0.012, 0.03, 0.11), (0, 0.004, -0.095), "OF_satin", "#33373e", seg=12)
        m.tube([(s * 0.026, 0.085, 0.0), (s * 0.028, 0.045, 0.012), (s * 0.028, 0.006, 0.006)], 0.005, "OF_satin", "#c4524a", seg=8)
        for a in (-28, 0, 28, 180):
            r = 0.034 if a != 180 else 0.02
            m.tube([(s * 0.028, 0.006, 0.006), (s * 0.028 + r * math.sin(math.radians(a)), 0.003, 0.006 + r * math.cos(math.radians(a)))], 0.0032, "OF_satin", "#c4524a", seg=6, r_end=0.0015)
    for k in range(5):
        m.box((0.022, 0.003, 0.1), (0.0085 * (k - 2), 0.092 + 0.001 * (k % 2), -0.175), "OF_satin", slate, rot=(-14, 4 * (2 - k), 0), r=0.001)
        m.box((0.022, 0.0032, 0.018), (0.0115 * (k - 2), 0.0815 + 0.001 * (k % 2), -0.217), "OF_satin", "#26292e", rot=(-14, 4 * (2 - k), 0), r=0.001)


@model("street")
def fountain(m) -> None:
    stone = "#cfc6b4"
    m.lathe([(0, 0), (2.03, 0), (2.03, 0.1), (1.95, 0.14), (1.92, 0.2), (1.92, 0.42), (1.98, 0.48), (2.02, 0.52), (2.02, 0.58), (1.98, 0.61), (1.74, 0.61), (1.7, 0.58), (1.7, 0.16), (0, 0.16)],
            mat="OF_concrete", color=stone, seg=72)
    for k in range(16):
        a = 2 * math.pi * k / 16
        with m.push(rot=(0, math.degrees(a), 0)):
            m.box((0.5, 0.2, 0.03), (0, 0.31, 1.915), "OF_concrete", shade(stone, 0.92), r=0.012)
            m.ball((0.12, 0.12, 0.05), (0, 0.31, 1.935), "OF_concrete", stone, seg=12)
    m.lathe([(1.72, 0.478), (1.2, 0.482), (0.6, 0.476), (0, 0.48)], mat="OF_water", color="#5fa3ad", seg=56)
    m.cyl(1.7, 0.01, (0, 0.17, 0), "OF_concrete", "#5d8a8c", bevel=0, seg=48)
    m.lathe([(0.52, 0.16), (0.52, 0.5), (0.44, 0.56), (0.32, 0.6), (0.24, 0.7), (0.2, 0.9), (0.24, 1.05), (0.34, 1.12), (0.3, 1.16), (0.42, 1.2), (0.78, 1.32), (0.9, 1.4), (0.92, 1.44), (0.88, 1.46), (0.8, 1.4), (0.14, 1.3),
             (0.12, 1.42), (0.18, 1.48), (0.16, 1.54), (0, 1.55)], mat="OF_concrete", color=stone, seg=56, wave=lambda a, y: 1 + (0.03 * math.cos(a * 12) if 1.18 < y < 1.42 else 0))
    m.lathe([(0.85, 1.418), (0.4, 1.422), (0, 1.42)], mat="OF_water", color="#7fc0cc", seg=48)
    for k in range(4):
        with m.push(rot=(0, 90 * k + 45, 0)):
            m.tube([(0, 0.88, 0.22), (0, 0.9, 0.42), (0, 0.8, 0.72), (0, 0.5, 0.9)], 0.014, "OF_water", "#cfeaf0", seg=7, smooth=6)
    m.scan("bronze_whale_statue", (0, 1.54, 0), size=(0, 0.72, 0), tris=4200)
    for k in range(24):
        a = 2 * math.pi * k / 24
        c, s = math.cos(a), math.sin(a)
        m.tube([(0.89 * c, 1.45, 0.89 * s), (1.0 * c, 1.42, 1.0 * s), (1.1 * c, 1.0, 1.1 * s), (1.13 * c, 0.48, 1.13 * s)], 0.009, "OF_water", "#cfeaf0", seg=5, smooth=5)
    for k in range(18):
        a, r = k * 2.399, 0.5 + 1.1 * ((k * 7) % 18) / 18
        m.cyl(0.024, 0.006, (r * math.cos(a), 0.18, r * math.sin(a)), "OF_brass", ("#d8b25a", "#c9cdd1")[k % 2], seg=10, bevel=0)


@model("street")
def billboard(m) -> None:
    for x in (-1.6, 1.6):
        m.box((0.2, 2.75, 0.09), (x, 1.375, -0.02), "OF_metal", "#6a7076", r=0.0)
        for z in (-0.1, 0.06):
            m.box((0.22, 2.75, 0.02), (x, 1.375, z), "OF_metal", "#7d8389", r=0.003)
        m.box((0.5, 0.05, 0.44), (x, 0.025, -0.02), "OF_metal", "#6a7076", r=0.006)
        m.box((0.62, 0.08, 0.5), (x, 0.0, -0.02), "OF_concrete", "#b0aca2", r=0.01)
        m.tube([(x, 0.05, -0.12), (x, 2.7, -0.12)], 0.02, "OF_metal", "#5d6369", seg=6)
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.cyl(0.02, 0.06, (x + sx * 0.2, 0.07, -0.02 + sz * 0.17), "OF_metal", GALVA, seg=6)
    m.box((5.2, 2.95, 0.2), (0, 4.2, -0.12), "OF_satin", "#24272b", r=0.012)
    m.box((4.94, 2.69, 0.006), (0, 4.2, -0.012), "StreetPoster", "#ffffff", r=0.0)
    for y in (2.79, 5.61):
        m.box((5.2, 0.13, 0.08), (0, y, 0.01), "OF_metal", "#3a3f45", r=0.012)
    for x in (-2.535, 2.535):
        m.box((0.13, 2.95, 0.08), (x, 4.2, 0.01), "OF_metal", "#3a3f45", r=0.012)
    for k in range(6):
        m.box((0.06, 2.9, 0.06), (-2.2 + 0.88 * k, 4.2, -0.235), "OF_metal", GALVA, r=0.0)
    # Passerelle d'entretien et projecteurs.
    m.box((5.0, 0.03, 0.55), (0, 2.6, 0.34), "OF_metal", "#7d8389", r=0.003)
    for k in range(20):
        m.box((0.2, 0.002, 0.45), (-2.38 + 0.25 * k, 2.617, 0.34), "OF_matte", "#26282b", r=0.0)
    m.tube([(-2.5, 2.85, 0.6), (2.5, 2.85, 0.6)], 0.011, "OF_metal", GALVA, seg=8)
    for x in (-2.48, -1.24, 0, 1.24, 2.48):
        m.tube([(x, 2.6, 0.6), (x, 2.86, 0.6)], 0.011, "OF_metal", GALVA, seg=8)
    for x in (-1.75, 0.0, 1.75):
        m.tube([(x, 5.66, 0.0), (x, 5.82, 0.3), (x, 5.8, 0.72)], 0.018, "OF_metal", "#3a3f45", seg=8, smooth=4)
        with m.push((x, 5.76, 0.76), (128, 0, 0)):
            m.box((0.34, 0.2, 0.1), (0, 0, 0), "OF_satin", "#1d1f22", r=0.02)
            m.box((0.3, 0.16, 0.004), (0, 0, 0.051), "OF_glow", "#fff4da", r=0.0)
    m.text("4x3 - ESPACE A LOUER", 0.07, (0, 2.79, 0.052), "OF_satin", "#c9ccd0", depth=0.001)


@model("street")
def shopping_cart(m) -> None:
    wire = "#c0c4c8"

    def basket(t, s, side):
        """Point du panier : t avance de l'arrière à l'avant, s monte du fond au bord."""
        z = -0.5 + 0.92 * t + (0.04 * s if t > 0.5 else -0.03 * s)
        width = 0.29 - 0.075 * t
        return (side * width * (0.86 + 0.14 * s), 0.52 + 0.075 * t + (0.4 - 0.1 * t) * s, z)
    for side in (-1, 1):
        for k in range(17):
            m.tube([basket(k / 16, 0, side), basket(k / 16, 1, side)], 0.0022, "OF_chrome", wire, seg=4)
        for s in (0, 0.25, 0.5, 0.75):
            m.tube([basket(0, s, side), basket(1, s, side)], 0.0026, "OF_chrome", wire, seg=4)
        m.tube([basket(0, 1, side), basket(1, 1, side)], 0.0065, "OF_chrome", wire, seg=8)
        m.tube([(side * 0.27, 0.13, -0.5), (side * 0.27, 0.2, -0.52), (side * 0.285, 0.56, -0.44), (side * 0.3, 0.9, -0.53), (side * 0.285, 1.0, -0.575)], 0.012, "OF_chrome", wire, seg=10, smooth=4)
        m.tube([(side * 0.27, 0.16, -0.5), (side * 0.2, 0.17, 0.4)], 0.012, "OF_chrome", wire, seg=10)
        m.tube([(side * 0.21, 0.6, 0.36), (side * 0.24, 0.4, -0.2), (side * 0.27, 0.2, -0.5)], 0.01, "OF_chrome", wire, seg=8, smooth=3)
    for k in range(13):
        t = k / 12
        m.tube([basket(t, 0, -1), basket(t, 0, 1)], 0.0022, "OF_chrome", wire, seg=4)
        x = -1 + 2 * t
        for end in (0, 1):
            a, b = basket(end, 0, 1), basket(end, 1, 1)
            m.tube([(a[0] * x, a[1], a[2]), (b[0] * x, b[1], b[2])], 0.0022, "OF_chrome", wire, seg=4)
        m.tube([(0.27 * x, 0.162, -0.46), (0.2 * x, 0.172, 0.36)], 0.0024, "OF_chrome", wire, seg=4)
    for end in (0, 1):
        for s in (0, 0.33, 0.66):
            m.tube([basket(end, s, -1), basket(end, s, 1)], 0.0026, "OF_chrome", wire, seg=4)
        m.tube([basket(end, 1, -1), basket(end, 1, 1)], 0.0065, "OF_chrome", wire, seg=8)
    m.tube([(-0.29, 1.0, -0.575), (0.29, 1.0, -0.575)], 0.014, "OF_chrome", wire, seg=10)
    m.tube([(-0.22, 1.0, -0.575), (0.22, 1.0, -0.575)], 0.019, "Paint_gloss", "#ffffff", seg=14)
    m.box((0.075, 0.05, 0.06), (0.255, 1.0, -0.56), "Paint_gloss", "#e2e2e2", r=0.01)
    m.box((0.3, 0.14, 0.004), (0, 0.82, 0.45), "Paint_gloss", "#ffffff", r=0.0)
    for x, z in ((-0.27, -0.5), (0.27, -0.5), (-0.2, 0.4), (0.2, 0.4)):
        m.cyl(0.055, 0.026, (x, 0.055, z), "OF_rubber", "#3a3c40", axis="x", seg=22, bevel=0.006)
        m.cyl(0.02, 0.034, (x, 0.055, z), "OF_chrome", wire, axis="x", seg=14)
        for s in (-1, 1):
            m.box((0.004, 0.11, 0.035), (x + s * 0.019, 0.1, z), "OF_chrome", wire, r=0.0)
    m.scan("cardboard_box_01", (0.03, 0.58, 0.0), rot=(0, 17, 0), size=(0.26, 0.2, 0.3), tris=500)


@model("street")
def antenna(m) -> None:
    m.lathe([(0.12, 0), (0.12, 0.012), (0.03, 0.02), (0.022, 0.05), (0.022, 3.0), (0, 3.0)], mat="OF_metal", color=GALVA, seg=16)
    m.tube([(0.0, 2.7, 0.03), (0.0, 2.7, 0.32)], 0.01, "OF_metal", GALVA, seg=8)
    for level in (2.2, 2.55, 2.9):
        m.tube([(-0.6 + (level - 2.2) * 0.25, level, 0.0), (0.6 - (level - 2.2) * 0.25, level, 0.0)], 0.009, "OF_metal", GALVA, seg=8)
        for k in range(9):
            x = -0.48 + 0.12 * k
            if abs(x) < 0.58 - (level - 2.2) * 0.25:
                m.tube([(x, level, -0.13 + 0.004 * k), (x, level, 0.13 - 0.004 * k)], 0.004, "OF_metal", "#b4b9bd", seg=6)
    with m.push((0, 1.15, 0.07), (-28, 14, 0)):
        dish = [(0.4 * t, 0.17 * t * t) for t in (k / 10 for k in range(11))]
        m.lathe([(r * 0.99, y - 0.008) for r, y in dish] + [(0.405, 0.176)] + list(reversed(dish)), mat="OF_satin", color="#dedcd4", seg=44, rot=(90, 0, 0), sharp=60)
        m.tube([(0, -0.36, 0.14), (0, -0.2, 0.34), (0, 0.0, 0.42)], 0.009, "OF_metal", GALVA, seg=8)
        m.cyl(0.028, 0.09, (0, 0, 0.42), "OF_satin", "#c9cbc8", axis="z", seg=18)
        m.box((0.1, 0.14, 0.06), (0, 0, -0.03), "OF_metal", "#7d8389", r=0.006)
    m.tube([(0.03, 1.1, 0.0), (0.035, 0.6, 0.02), (0.05, 0.1, 0.03), (0.16, 0.012, 0.06)], 0.006, "OF_rubber", BLACK, seg=6, smooth=4)


@model("street")
def solar_panel(m) -> None:
    with m.push((0, 0.52, 0), (32, 0, 0)):
        m.box((1.74, 0.035, 1.04), (0, 0, 0), "OF_metal", "#b9bdc1", r=0.003)
        m.box((1.69, 0.004, 0.99), (0, 0.018, 0), "OF_gloss", "#0d1524", r=0.0)
        for i in range(10):
            for j in range(6):
                m.tile(0.158, 0.156, (-0.752 + 0.167 * i, 0.0208, -0.41 + 0.164 * j), "OF_gloss", shade("#1b2f5c", 0.85 + 0.3 * m.random.random()), rot=(-90, 0, 0))
        for i in range(10):
            for d in (-0.04, 0.04):
                m.tile(0.003, 0.97, (-0.752 + 0.167 * i + d, 0.0213, 0), "OF_chrome", "#aab0b6", rot=(-90, 0, 0))
        m.box((0.16, 0.03, 0.12), (0, -0.03, -0.35), "OF_satin", BLACK, r=0.006)
    for x in (-0.6, 0.6):
        m.tube([(x, 0.03, -0.42), (x, 0.76, -0.42)], 0.017, "OF_metal", GALVA, seg=8)
        m.tube([(x, 0.03, 0.44), (x, 0.24, 0.42)], 0.017, "OF_metal", GALVA, seg=8)
        m.tube([(x, 0.02, -0.46), (x, 0.02, 0.48)], 0.017, "OF_metal", GALVA, seg=8)
        m.tube([(x, 0.05, 0.4), (x, 0.7, -0.4)], 0.011, "OF_metal", GALVA, seg=8)
        for z in (-0.36, 0.38):
            m.box((0.3, 0.1, 0.16), (x, 0.05, z), "OF_concrete", "#b7b2a6", r=0.012)


@model("street")
def kebab_spit(m) -> None:
    m.box((0.5, 0.1, 0.5), (0, 0.07, 0), "OF_metal", "#b4b9bd", r=0.012, seg=3)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.cyl(0.02, 0.022, (sx * 0.2, 0.011, sz * 0.2), "OF_rubber", BLACK, seg=14)
    m.lathe([(0.0, 0.125), (0.19, 0.125), (0.2, 0.15), (0.205, 0.15), (0.195, 0.118)], (0, 0, 0.05), "OF_chrome", "#c9cdd1", seg=36)
    m.cyl(0.008, 0.98, (0, 0.6, 0.05), "OF_chrome", "#c9cdd1", seg=12)

    def slices(a, y):
        return 1 + 0.035 * noise.noise(Vector((math.cos(a) * 2, y * 45, math.sin(a) * 2))) * 2 + 0.03 * noise.noise(Vector((math.cos(a) * 5, y * 16, math.sin(a) * 5)))
    for k in range(9):
        y0 = 0.2 + 0.068 * k
        r = 0.088 + 0.008 * k
        tone = ("#7a3d1c", "#9a5428", "#6b3016", "#a8622f", "#84431f")[k % 5]
        m.lathe([(r * 0.8, y0), (r * 1.02, y0 + 0.012), (r * 1.05, y0 + 0.034), (r * 1.02, y0 + 0.058), (r * 0.8, y0 + 0.07)], (0, 0, 0.05), "OF_satin", tone, seg=30, wave=slices, sharp=60)
    m.lathe([(0.13, 0.81), (0.12, 0.84), (0.03, 0.86), (0, 0.86)], (0, 0, 0.05), "OF_satin", "#8a4a26", seg=26, wave=slices)
    m.ball((0.09, 0.07, 0.09), (0, 0.89, 0.05), "OF_satin", "#c23b2c", seg=18)
    m.box((0.42, 0.9, 0.08), (0, 0.57, -0.25), "OF_metal", "#a4a9ae", r=0.014, seg=3)
    for k in range(4):
        m.box((0.34, 0.15, 0.01), (0, 0.27 + 0.19 * k, -0.208), "OF_glow", "#8a2c0c", r=0.004)
        for j in range(5):
            m.box((0.32, 0.009, 0.008), (0, 0.215 + 0.19 * k + 0.028 * j, -0.2), "OF_glow", "#ff7a2a", r=0.0)
        m.cyl(0.014, 0.02, (0.23, 0.27 + 0.19 * k, -0.235), "OF_satin", BLACK, axis="x", seg=14)
    m.box((0.44, 0.03, 0.34), (0, 1.03, -0.12), "OF_metal", "#b4b9bd", r=0.006)
    m.cyl(0.05, 0.06, (0, 1.06, 0.03), "OF_metal", "#7d8389", seg=20)


@model("street")
def shelf_goods(m) -> None:
    """Gondole d'épicerie : bouteilles, boîtes, paquets et étiquettes de prix."""
    for x in (-0.905, 0.905):
        m.box((0.03, 1.98, 0.46), (x, 0.99, 0), "OF_metal", "#8f9499", r=0.004)
    m.box((1.8, 1.9, 0.012), (0, 1.0, -0.22), "OF_metal", "#7d8389", r=0.0)
    m.box((1.8, 0.1, 0.44), (0, 0.05, 0), "OF_metal", "#6d7278", r=0.004)
    m.box((1.84, 0.03, 0.48), (0, 1.985, 0), "OF_metal", "#8f9499", r=0.004)
    tones = ("#b8332f", "#2f5f8f", "#c98f2c", "#3f7a48", "#e2dccb", "#6d3a5a", "#2a8a8a", "#c9628e")
    for level in range(5):
        y = 0.115 + 0.375 * level
        m.box((1.79, 0.02, 0.43), (0, y - 0.01, 0), "OF_metal", "#a9aeb3", r=0.002)
        m.box((1.79, 0.03, 0.006), (0, y - 0.012, 0.218), "OF_satin", "#e8e8e4", r=0.0)
        x = -0.86
        while x < 0.8:
            kind = m.random.randrange(4)
            tone = m.random.choice(tones)
            facing = m.random.randrange(2, 4)
            w = (0.07, 0.065, 0.12, 0.13)[kind]
            for f in range(facing):
                cx = x + w * (f + 0.5)
                if cx > 0.85:
                    break
                for z in (0.12, -0.05)[:1 if kind == 3 else 2]:
                    if kind == 0:
                        m.lathe([(0.0, 0.0), (0.028, 0.0), (0.028, 0.15), (0.012, 0.21), (0.012, 0.245), (0.0, 0.245)], (cx, y, z), "OF_gloss", shade(tone, 0.9), seg=10)
                        if z > 0:
                            m.cyl(0.0286, 0.06, (cx, y + 0.08, z), "OF_satin", "#ece6d2", seg=10, bevel=0, caps=False)
                    elif kind == 1:
                        m.cyl(0.03, 0.11, (cx, y + 0.055, z), "OF_metal", tone, seg=10, bevel=0.003)
                        m.cyl(0.03, 0.11, (cx, y + 0.166, z), "OF_metal", tone, seg=10, bevel=0.003)
                    elif kind == 2:
                        m.box((0.112, 0.2, 0.06), (cx, y + 0.1, z), "OF_cardboard" if tone == "#e2dccb" else "OF_satin", tone, r=0.0)
                        if z > 0:
                            m.tile(0.09, 0.06, (cx, y + 0.13, z + 0.031), "OF_satin", "#f0ead8")
                            m.tile(0.05, 0.03, (cx, y + 0.06, z + 0.031), "OF_satin", shade(tone, 1.5))
                    else:
                        m.cushion((0.12, 0.17, 0.06), (cx, y + 0.085, z), "OF_gloss", tone, puff=0.15, n=2, square=5)
                        if z > 0:
                            m.tile(0.08, 0.05, (cx, y + 0.095, z + 0.0345), "OF_satin", "#f0ead8")
            m.tile(0.05, 0.022, (x + w, y - 0.012, 0.2225), "OF_matte", "#e2c23a")
            x += w * facing + 0.02


@model("street")
def statue_jm(m) -> None:
    """Jean-Michel en bronze : le vrai personnage du jeu, posé, une boîte de
    nouilles brandie vers l'avenir."""
    bronze = "#8a6d42"
    m.box((1.24, 0.1, 1.24), (0, 0.05, 0), "OF_concrete", "#b9b2a4", r=0.012)
    m.box((1.1, 0.94, 1.1), (0, 0.55, 0), "OF_marble", "#dcd6ca", r=0.01)
    m.box((1.22, 0.09, 1.22), (0, 1.05, 0), "OF_concrete", "#c9c2b4", r=0.02, seg=3)
    m.box((0.78, 0.34, 0.014), (0, 0.6, 0.556), "OF_brass", bronze, r=0.006)
    m.text("JEAN-MICHEL", 0.088, (0, 0.665, 0.564), "OF_matte", "#231a0f", depth=0.0015)
    m.text("visionnaire (selon lui)", 0.044, (0, 0.555, 0.564), "OF_matte", "#231a0f", depth=0.0015)
    m.screws([(sx * 0.36, 0.6 + sy * 0.14, 0.566) for sx in (-1, 1) for sy in (-1, 1)], 0.009, color="#c9a050")
    turns = {"upperarm_l": ((0, 1, 0), 74), "lowerarm_l": ((1, 0, 0), -34), "hand_l": ((0, 1, 0), 8),
             "upperarm_r": ((0, 1, 0), 58), "lowerarm_r": ((1, 0.4, 0), -46), "Head": ((1, 0, 0), -12), "thigh_l": ((1, 0, 0), -9),
             "calf_l": ((1, 0, 0), 12), "thigh_r": ((0, 1, 0), 3), "spine_02": ((1, 0, 0), -5)}
    hand = m.person("person_male", turns, (0, 1.095, 0), 1.08, "OF_brass", bronze, skip=("Hair_Beard", "Hair_Buzzed", "Hair_Long", "Icosphere"))
    m.box((0.05, 0.32, 0.012), (0, 1.095 + 1.31 * 1.08, 0.135), "OF_brass", "#c9a050", rot=(-9, 0, 0), r=0.006)
    with m.push((hand.x, hand.y + 0.05, hand.z), (0, 20, 0)):
        rows = [[(-w, y, -w), (w, y, -w), (w, y, w), (-w, y, w)] for w, y in ((0.05, -0.02), (0.07, 0.12))]
        m.loft(rows, mat="OF_brass", color=bronze, sharp=20)
        for k in range(4):
            with m.push((0, 0.12, 0), (0, 90 * k, 0)):
                m.box((0.12, 0.05, 0.004), (0, 0.02, 0.078), "OF_brass", bronze, rot=(38, 0, 0), r=0.0)
        for k in range(9):
            a = k * 0.7
            m.torus(0.026, 0.0055, (0.026 * math.cos(a), 0.125 + 0.002 * k, 0.026 * math.sin(a)), "OF_brass", "#c9a050", rot=(20 * math.sin(k), 0, 25 * math.cos(k)), seg=14, ring=6)
        for s in (-1, 1):
            m.tube([(0.01 * s, 0.1, 0), (0.05 + 0.02 * s, 0.33, 0.02)], 0.004, "OF_brass", bronze, seg=6)
