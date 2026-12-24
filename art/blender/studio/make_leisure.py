"""Détente, folies de bureau et couchages."""

from __future__ import annotations

import math

import kit  # noqa: F401  (charge bpy avant mathutils)
from mathutils import Vector, noise

from kit import shade
from registry import model

BLACK = "#1b1c1f"
DARK = "#2a2c30"
STEEL = "#b4b8bd"


@model("props")
def ping_pong(m) -> None:
    for side in (-1, 1):
        m.box((1.345, 0.022, 1.5), (side * 0.676, 0.76, 0), "OF_satin", "#1f4f7d", r=0.003)
        m.box((1.33, 0.05, 0.03), (side * 0.676, 0.725, 0.72), "OF_satin", DARK, r=0.004)
        m.box((1.33, 0.05, 0.03), (side * 0.676, 0.725, -0.72), "OF_satin", DARK, r=0.004)
        for z in (-0.74, 0.74):
            m.box((1.345, 0.001, 0.02), (side * 0.676, 0.7716, z), "OF_satin", "#eeeeea", r=0.0)
        m.box((1.345, 0.001, 0.006), (side * 0.676, 0.7716, 0), "OF_satin", "#eeeeea", r=0.0)
        m.box((0.02, 0.001, 1.5), (side * 1.338, 0.7716, 0), "OF_satin", "#eeeeea", r=0.0)
        for z in (-0.55, 0.55):
            m.tube([(side * 1.12, 0.72, z), (side * 1.12, 0.06, z)], 0.019, "OF_satin", DARK)
            m.tube([(side * 1.12, 0.3, z), (side * 0.55, 0.72, z)], 0.011, "OF_satin", DARK)
            m.cyl(0.04, 0.03, (side * 1.12, 0.04, z), "OF_rubber", BLACK, axis="z", bevel=0.008)
        m.tube([(side * 1.12, 0.22, -0.55), (side * 1.12, 0.22, 0.55)], 0.013, "OF_satin", DARK)
    for z in (-0.8, 0.8):
        m.box((0.03, 0.17, 0.02), (0, 0.84, z), "OF_satin", BLACK, r=0.004)
        m.box((0.05, 0.06, 0.09), (0, 0.745, z * 0.96), "OF_satin", BLACK, r=0.005)
    m.box((0.006, 0.014, 1.58), (0, 0.918, 0), "OF_fabric", "#f2f2ee", r=0.0)
    for k in range(53):
        m.box((0.0015, 0.135, 0.0022), (0, 0.845, -0.78 + 0.03 * k), "OF_matte", "#23262b", r=0.0)
    for k in range(7):
        m.box((0.0015, 0.0022, 1.58), (0, 0.782 + 0.02 * k, 0), "OF_matte", "#23262b", r=0.0)
    for at, turn, tone in (((-0.95, 0.785, 0.35), 30, "#b3312c"), ((0.8, 0.785, -0.42), 200, "#1a1a1c")):
        with m.push(at, (0, turn, 0)):
            m.cyl(0.078, 0.012, (0, 0, 0), "OF_rubber", tone, bevel=0.003, seg=32)
            m.cyl(0.079, 0.005, (0, 0, 0), "OF_oak", bevel=0.0, seg=32)
            m.box((0.028, 0.02, 0.105), (0, 0, 0.12), "OF_oak", r=0.008, seg=3, grain="z")
    m.ball(0.02, (-0.55, 0.7915, 0.2), "OF_satin", "#f3f1ea")


@model("props")
def baby_foot(m) -> None:
    for x in (-0.6, 0.6):
        m.box((0.03, 0.34, 0.74), (x, 0.82, 0), "OF_oak", "#b98f66", r=0.006, grain="z")
        m.box((0.004, 0.09, 0.2), (x * 0.973, 0.865, 0), "OF_matte", "#0d0d0e", r=0.0)
    for z in (-0.355, 0.355):
        m.box((1.2, 0.34, 0.03), (0, 0.82, z), "OF_oak", "#b98f66", r=0.006)
        m.box((1.24, 0.02, 0.05), (0, 0.995, z), "OF_satin", BLACK, r=0.006)
    for x in (-0.605, 0.605):
        m.box((0.05, 0.02, 0.76), (x, 0.995, 0), "OF_satin", BLACK, r=0.006)
    m.box((1.17, 0.015, 0.69), (0, 0.79, 0), "OF_satin", "#2d6b3c", r=0.0)
    m.torus(0.085, 0.002, (0, 0.798, 0), "OF_satin", "#e6e8e4", seg=36, ring=4)
    m.box((0.005, 0.001, 0.69), (0, 0.798, 0), "OF_satin", "#e6e8e4", r=0.0)
    for side in (-1, 1):
        m.tube([(side * 0.58, 0.798, -0.18), (side * 0.4, 0.798, -0.18), (side * 0.4, 0.798, 0.18), (side * 0.58, 0.798, 0.18)], 0.0024, "OF_satin", "#e6e8e4", seg=4)
        for z in (-0.3, 0.3):
            m.box((0.075, 0.76, 0.075), (side * 0.53, 0.38, z), "OF_oak", "#8d6a49", r=0.008, grain="y", taper=1.0)
            m.cyl(0.03, 0.03, (side * 0.53, 0.015, z), "OF_rubber", BLACK)
        m.box((0.05, 0.05, 0.56), (side * 0.53, 0.25, 0), "OF_oak", "#8d6a49", r=0.006, grain="z")
    rows = [(-0.49, 1, 0), (-0.35, 2, 0), (-0.21, 3, 1), (-0.07, 5, 0), (0.07, 5, 1), (0.21, 3, 0), (0.35, 2, 1), (0.49, 1, 1)]
    for k, (x, count, team) in enumerate(rows):
        slide = (0.03, -0.05, 0.04, -0.02)[k % 4]
        m.cyl(0.0085, 1.12, (x, 0.905, slide), "OF_chrome", "#d5d8dc", axis="z", seg=12)
        end = 1 if team == 0 else -1
        m.cyl(0.018, 0.12, (x, 0.905, slide + end * 0.6), "OF_oak" if team else "OF_satin", "#6d4a30" if team else BLACK, axis="z", bevel=0.007, seg=16)
        for z in (-0.355, 0.355):
            m.cyl(0.019, 0.044, (x, 0.905, z), "OF_satin", BLACK, axis="z", seg=16)
        tone = "#b02a2a" if team else "#24508f"
        for p in range(count):
            z = slide + (p - (count - 1) / 2) * (0.62 / max(count, 3))
            with m.push((x, 0.905, z), (0, 0, (8, -14, 20, 4)[k % 4])):
                m.box((0.022, 0.055, 0.03), (0, 0.005, 0), "OF_satin", tone, r=0.008, seg=3)
                m.ball(0.0125, (0, 0.045, 0), "OF_satin", "#e0b48e", seg=12)
                m.box((0.016, 0.055, 0.022), (0, -0.045, 0), "OF_satin", "#f0f0ec", r=0.005)
                m.box((0.024, 0.02, 0.024), (0.003, -0.08, 0), "OF_satin", "#17181a", r=0.004)
    m.ball(0.017, (0.13, 0.815, 0.09), "OF_satin", "#f1ece0", seg=16)
    for k in range(10):
        m.box((0.012, 0.012, 0.012), (-0.624, 0.975, -0.2 + 0.018 * k + (0.05 if k > 3 else 0)), "OF_satin", "#c9302c" if k % 5 else "#f0c23a", r=0.002)


@model("props")
def arcade(m) -> None:
    profile = [(-0.35, 0.03), (0.3, 0.03), (0.3, 0.8), (0.42, 0.9), (0.42, 0.97), (0.2, 1.06), (0.1, 1.5), (0.33, 1.6), (0.33, 1.82), (-0.2, 1.82), (-0.35, 1.7)]
    for x in (-0.335, 0.335):
        m.side(profile, 0.024, (x, 0, 0), mat="Paint_satin", color="#f2f2f2", r=0.003)
        edge = [(x, y, z) for z, y in profile]
        m.tube(edge, 0.013, "OF_rubber", "#1a1a1c", seg=6, closed=True)
    inner = [(-0.33, 0.05), (0.27, 0.05), (0.27, 0.79), (0.39, 0.885), (0.39, 0.93), (0.17, 1.03), (0.06, 1.5), (0.3, 1.61), (0.3, 1.79), (-0.19, 1.79), (-0.33, 1.68)]
    m.side(inner, 0.65, mat="OF_satin", color="#17181b", r=0.003)
    with m.push((0, 1.275, 0.128), (-13.2, 0, 0)):
        m.box((0.6, 0.45, 0.02), (0, 0, -0.004), "OF_satin", "#0b0b0d", r=0.006)
        m.box((0.5, 0.37, 0.002), (0, 0, 0.007), "OF_glow", "#0d0a24", r=0.0)
        # Partie en cours : envahisseurs, vaisseau, score.
        alien = ("0100010", "0011100", "0110110", "1111111", "1011101", "0100010")
        for row in range(3):
            for column in range(5):
                tone = ("#ff5d8f", "#ffd166", "#5ce1e6")[row]
                for y, line in enumerate(alien):
                    for x, bit in enumerate(line):
                        if bit == "1":
                            m.box((0.0066, 0.0066, 0.001), (-0.17 + 0.078 * column + 0.0068 * x, 0.105 - 0.066 * row - 0.0068 * y, 0.0085), "OF_glow", tone, r=0.0)
        m.box((0.044, 0.01, 0.001), (0.04, -0.155, 0.0085), "OF_glow", "#8cff9b", r=0.0)
        m.box((0.012, 0.012, 0.001), (0.04, -0.144, 0.0085), "OF_glow", "#8cff9b", r=0.0)
        m.box((0.003, 0.03, 0.001), (0.04, -0.09, 0.0085), "OF_glow", "#ffffff", r=0.0)
        m.text("HI 404000", 0.028, (0.0, 0.158, 0.0085), "OF_glow", "#ffffff", depth=0.0003)
    m.box((0.62, 0.17, 0.004), (0, 1.71, 0.302), "OF_glow", "#5a2c8f", r=0.0)
    m.text("OVERFIGHT", 0.092, (0, 1.71, 0.306), "OF_glow", "#ffe07a", depth=0.001)
    with m.push((0, 0.982, 0.29), (24.5, 0, 0)):
        m.box((0.63, 0.008, 0.22), (0, 0.002, 0), "OF_metal", "#33363c", r=0.002)
        for side in (-1, 1):
            m.cyl(0.024, 0.006, (side * 0.22, 0.008, 0.0), "OF_satin", BLACK)
            m.cyl(0.0055, 0.06, (side * 0.22, 0.035, 0.0), "OF_chrome", "#d5d8dc")
            m.ball(0.017, (side * 0.22, 0.072, 0.0), "OF_gloss", ("#c62a2a", "#2458b8")[side > 0])
            for k in range(6):
                m.cyl(0.0135, 0.014, (side * 0.22 - side * (0.065 + 0.034 * (k % 3)), 0.011, -0.022 + 0.04 * (k // 3) - 0.007 * (k % 3)), "OF_gloss",
                      ("#e8b52c", "#e8e8e4", "#2f8f55")[k % 3], bevel=0.004, seg=18)
    m.box((0.28, 0.24, 0.012), (0, 0.42, 0.275), "OF_metal", "#2f3237", r=0.004)
    for x in (-0.06, 0.06):
        m.box((0.055, 0.085, 0.012), (x, 0.44, 0.284), "OF_satin", "#0e0f11", r=0.004)
        m.box((0.032, 0.045, 0.004), (x, 0.45, 0.291), "OF_glow", "#d2422f", r=0.0)
        m.box((0.004, 0.026, 0.004), (x, 0.45, 0.2935), "OF_matte", "#000000", r=0.0)
    m.vents(0.42, 0.06, (0, 1.575, 0.21), 5, rot=(65, 0, 0))


def can(m, at, tone: str, label: str = "") -> None:
    with m.push(at, (0, m.random.uniform(-50, 50), 0)):
        m.lathe([(0, 0.004), (0.024, 0.004), (0.026, 0.0), (0.033, 0.01), (0.033, 0.118), (0.027, 0.128), (0.0275, 0.131), (0.025, 0.131), (0.024, 0.127), (0, 0.127)],
                mat="OF_metal", color="#d4d7da", seg=24)
        m.cyl(0.0333, 0.098, (0, 0.064, 0), "OF_metal", tone, bevel=0.0, seg=24, caps=False)
        for a in (0, 180):
            with m.push(rot=(0, a, 0)):
                m.extrude([(-0.004, 0.02), (0.012, 0.02), (0.002, 0.0), (0.012, 0.0), (-0.008, -0.028), (0.0, -0.006), (-0.01, -0.006)], 0.0012,
                          (0, 0.066, 0.0335), "OF_satin", "#f2f2ee", r=0.0)
        m.box((0.011, 0.0015, 0.022), (0, 0.1285, 0.004), "OF_metal", "#c0c4c8", r=0.0007)


@model("props")
def can_pyramid(m) -> None:
    for row, tone in enumerate(("#2f9e5b", "#2a62a8", "#b8332f")):
        for k in range(4 - row):
            can(m, (0.08 * k + 0.04 * row - 0.04, 0.131 * row, 0), tone)


@model("props")
def pizza_stack(m) -> None:
    for k in range(7):
        with m.push((0.012 * k * (1 if k % 2 else -0.4), 0.048 * k, 0.008 * (k % 3)), (0, 7 * k + m.random.uniform(-5, 5), 0)):
            m.box((0.4, 0.043, 0.4), (0, 0.0225, 0), "OF_cardboard", shade("#c79a67", 0.94 + 0.03 * (k % 3)), r=0.0025, seg=1)
            m.box((0.402, 0.0012, 0.402), (0, 0.033, 0), "OF_cardboard", "#8a6440", r=0.0)
            m.box((0.12, 0.012, 0.0015), (0, 0.037, 0.2005), "OF_cardboard", "#8a6440", r=0.0)
            if k == 6:
                m.cyl(0.125, 0.0008, (0, 0.0445, 0), "OF_matte", "#a8322a", bevel=0, seg=32)
                m.cyl(0.112, 0.0008, (0, 0.045, 0), "OF_cardboard", "#c79a67", bevel=0, seg=32)
                m.text("PIZZA", 0.07, (0, 0.0456, -0.012), "OF_matte", "#a8322a", rot=(-90, 0, 0), depth=0.0002)
                m.text("DE LA PROD", 0.028, (0, 0.0456, 0.043), "OF_matte", "#2f6b3a", rot=(-90, 0, 0), depth=0.0002)
            for spot in range(2):
                m.cyl(0.02 + 0.014 * m.random.random(), 0.0006, (m.random.uniform(-0.16, 0.16), 0.0442, m.random.uniform(-0.16, 0.16)), "OF_cardboard", "#a67a4a", bevel=0, seg=14)


@model("props")
def lava_lamp(m) -> None:
    m.lathe([(0, 0), (0.06, 0), (0.06, 0.006), (0.036, 0.055), (0.034, 0.062), (0.046, 0.1), (0.044, 0.104), (0, 0.104)], mat="OF_metal", color="#c4c8cc", seg=36)
    glass = [(0.043, 0.1), (0.052, 0.15), (0.05, 0.2), (0.041, 0.28), (0.031, 0.35)]
    m.lathe([(0, 0.101)] + [(r * 0.94, y) for r, y in glass] + [(0, 0.35)], mat="Paint_glow", color="#565656", seg=28)
    for x, y, z, w, h in ((0, 0.125, 0, 0.074, 0.05), (0.006, 0.18, 0.02, 0.05, 0.062), (-0.012, 0.24, 0.018, 0.034, 0.04), (0.008, 0.29, 0.014, 0.026, 0.034), (-0.004, 0.325, 0.012, 0.018, 0.02)):
        m.ball((w, h, w), (x, y, z + 0.012), "Paint_glow", "#ffffff", seg=16)
    m.lathe(glass, mat="OF_glass", color="#ffffff", seg=36)
    m.lathe([(0, 0.415), (0.017, 0.415), (0.033, 0.349), (0, 0.346)][::-1], mat="OF_metal", color="#c4c8cc", seg=36)


@model("props")
def flamingo(m) -> None:
    pink = "#e0708f"

    def feathers(p):
        k = noise.noise(Vector((p.x * 9, p.y * 7, p.z * 16)))
        tail = max(0.0, -p.x - 0.12)
        return Vector((p.x * 1.1 - tail * 0.5, p.y * (1 + 0.05 * k) + tail * 0.35, p.z * (1 + 0.06 * k) * (1 - tail)))
    m.ball((0.42, 0.25, 0.24), (-0.02, 0.86, 0), "OF_satin", pink, seg=40, deform=feathers)
    for side in (-1, 1):
        for row in range(3):
            for k in range(6):
                m.ball((0.15 - 0.012 * row, 0.012, 0.055), (0.05 - 0.045 * k, 0.9 - 0.032 * row, side * (0.105 + 0.007 * row)), "OF_satin", shade(pink, 1.08 - 0.08 * row),
                       rot=(side * 72, 0, 12 + 3 * k), seg=10)
    m.tube([(0.14, 0.89, 0), (0.24, 0.96, 0), (0.2, 1.08, 0), (0.12, 1.19, 0), (0.16, 1.31, 0), (0.22, 1.33, 0)], 0.045, "OF_satin", pink, seg=18, smooth=8, r_end=0.026)
    m.ball((0.1, 0.08, 0.07), (0.235, 1.33, 0), "OF_satin", pink, seg=22)
    m.tube([(0.265, 1.33, 0), (0.305, 1.32, 0), (0.33, 1.285, 0)], 0.023, "OF_satin", "#f0dcc8", seg=14, smooth=5, r_end=0.012)
    m.tube([(0.325, 1.292, 0), (0.333, 1.27, 0), (0.327, 1.25, 0)], 0.0135, "OF_satin", "#1a1a1c", seg=14, smooth=5, r_end=0.004)
    for side in (-1, 1):
        m.ball(0.0085, (0.25, 1.342, side * 0.031), "OF_gloss", "#f3d23c", seg=12)
        m.ball(0.005, (0.253, 1.3425, side * 0.0375), "OF_gloss", "#0c0c0d", seg=10)
    m.tube([(-0.01, 0.76, 0.03), (-0.02, 0.42, 0.03), (-0.01, 0.02, 0.03)], 0.0085, "OF_satin", "#c9607c", seg=10)
    m.ball(0.015, (-0.02, 0.42, 0.03), "OF_satin", "#c9607c", seg=12)
    m.tube([(-0.02, 0.76, -0.03), (-0.04, 0.5, -0.04), (0.13, 0.62, -0.03), (0.15, 0.58, -0.03)], 0.0085, "OF_satin", "#c9607c", seg=10)
    m.cyl(0.13, 0.02, (-0.01, 0.01, 0.02), "OF_satin", "#d8d2c6", seg=36, bevel=0.006)


@model("props")
def gong(m) -> None:
    wood = "#7c5236"
    for x in (-0.48, 0.48):
        m.box((0.06, 1.62, 0.06), (x, 0.84, 0), "OF_oak", wood, r=0.006, grain="y")
        m.box((0.09, 0.05, 0.46), (x, 0.045, 0), "OF_oak", wood, r=0.01, grain="z")
        for side in (-1, 1):
            m.tube([(x, 0.07, side * 0.19), (x, 0.3, side * 0.02)], 0.014, "OF_oak", wood, seg=8)
    m.box((1.2, 0.07, 0.075), (0, 1.63, 0), "OF_oak", wood, r=0.008)
    m.box((0.92, 0.04, 0.04), (0, 0.18, 0), "OF_oak", wood, r=0.006)
    for x in (-0.57, 0.57):
        m.box((0.05, 0.09, 0.085), (x, 1.65, 0), "OF_oak", wood, r=0.012)

    def hammered(a, y):
        return 1.0 + 0.0012 * math.sin(a * 41)
    face = [(0, 0.035), (0.05, 0.034), (0.085, 0.022), (0.1, 0.012)]
    face += [(0.1 + 0.022 * k, 0.012 - (0.0022 if k % 2 else 0.0)) for k in range(1, 11)]
    face += [(0.335, 0.008), (0.35, -0.004), (0.35, -0.045), (0.34, -0.045), (0.335, -0.008), (0, 0.004)]
    m.lathe(face[::-1], (0, 1.15, 0), "OF_brass", "#c09040", seg=64, rot=(90, 0, 0), wave=hammered)
    for x in (-0.2, 0.2):
        m.tube([(x, 1.6, 0), (x * 0.98, 1.43, -0.03)], 0.006, "OF_fabric", "#8c2b28", seg=8)
    m.tube([(0.56, 1.58, 0.05), (0.56, 1.15, 0.055)], 0.01, "OF_oak", "#b98f66", seg=10)
    m.ball((0.075, 0.09, 0.075), (0.56, 1.1, 0.055), "OF_fabric", "#d9cdb4", seg=18)


@model("props")
def hammock(m) -> None:
    for side in (-1, 1):
        m.tube([(side * 1.02, 0.0, 0), (side * 1.14, 0.8, 0), (side * 1.18, 1.52, 0)], 0.034, "OF_oak", "#a67a52", seg=14, smooth=4)
        m.box((0.09, 0.05, 0.9), (side * 0.98, 0.03, 0), "OF_oak", "#a67a52", r=0.012, grain="z")
        m.torus(0.03, 0.005, (side * 1.14, 1.4, 0), "OF_chrome", "#c8ccd0", axis="z", seg=16, ring=8)
        m.cyl(0.016, 0.74, (side * 0.84, 0.98, 0), "OF_oak", "#b98f66", axis="z")
        for k in range(9):
            m.tube([(side * 1.12, 1.385, 0), (side * 0.84, 0.985, -0.34 + 0.085 * k)], 0.0028, "OF_fabric", "#e8dfca", seg=4)
    m.box((1.96, 0.045, 0.07), (0, 0.04, 0), "OF_oak", "#a67a52", r=0.01)

    def sag(u, v):
        return 0.98 - 0.44 * (1 - u * u) - 0.09 * (1 - v * v) * (1 - u * u) + 0.006 * math.sin(v * 24) * (1 - u ** 4)
    stripes = ("#c8733a", "#eadfc8", "#8f3f2c", "#eadfc8", "#c8733a", "#eadfc8", "#8f3f2c")
    for k, tone in enumerate(stripes):
        low = -1 + 2 * k / len(stripes)
        mid = low + 1 / len(stripes)
        m.grid(1.68, 0.76 / len(stripes) + 0.001, lambda u, v, c=mid: sag(u, c + v / len(stripes)), (0, 0, 0.38 * mid), "OF_fabric", tone, 18, 0.008)


@model("props")
def yoga_ball(m) -> None:
    profile = []
    for k in range(41):
        a = -math.pi / 2 + math.pi * k / 40
        ridge = 1 + (0.006 if abs(math.sin(a)) < 0.78 and k % 2 == 0 else 0.0)
        profile.append((0.325 * math.cos(a) * ridge if 0 < k < 40 else 0.0, 0.325 + 0.325 * math.sin(a)))
    m.lathe(profile, mat="Paint_rubber", color="#efefef", seg=56, sharp=180)
    m.cyl(0.014, 0.008, (0, 0.65, 0), "OF_rubber", "#e8e8e8", seg=16)


@model("props")
def kombucha_tap(m) -> None:
    m.box((0.8, 0.94, 0.5), (0, 0.5, 0), "OF_planks", "#d8c0a0", r=0.006, grain="y")
    m.box((0.86, 0.045, 0.56), (0, 0.985, 0), "OF_oak", "#8a6546", r=0.008)
    m.box((0.76, 0.04, 0.46), (0, 0.02, 0), "OF_satin", BLACK, r=0.003)
    for x, tone in ((-0.2, "#c98a2c"), (0.2, "#b3562a")):
        m.lathe([(0, 1.02), (0.15, 1.02), (0.165, 1.04), (0.165, 1.4), (0.14, 1.45), (0.14, 1.47)], (x, 0, 0), "OF_glass", "#ffffff", seg=36)
        m.cyl(0.156, 0.33, (x, 1.2, 0), "OF_glass_dark", tone, seg=32)
        m.lathe([(0, 1.355), (0.15, 1.36), (0.15, 1.375), (0.06, 1.385), (0, 1.38)], (x, 0, 0), "OF_leather", "#e2c79a", seg=28)
        m.cyl(0.146, 0.025, (x, 1.48, 0), "OF_oak", "#8a6546", seg=32)
        m.ball(0.022, (x, 1.505, 0), "OF_oak", "#8a6546", seg=14)
        m.cyl(0.013, 0.07, (x, 1.075, 0.19), "OF_brass", "#c9a050", axis="z")
        m.cyl(0.011, 0.05, (x, 1.055, 0.215), "OF_brass", "#c9a050")
        m.box((0.014, 0.05, 0.014), (x, 1.11, 0.205), "OF_satin", BLACK, r=0.005)
        m.box((0.13, 0.09, 0.003), (x, 1.24, 0.166), "OF_cardboard", "#e6d9bb", r=0.0)
        m.text("2019", 0.04, (x, 1.24, 0.168), "OF_matte", "#3a2a1c", depth=0.0004)
    m.box((0.5, 0.26, 0.01), (0, 0.62, 0.254), "OF_matte", "#24272a", r=0.004)
    m.text("KOMBUCHA", 0.075, (0, 0.65, 0.26), "OF_matte", "#f0ead8", depth=0.0005)
    m.text("cuvee serie A", 0.036, (0, 0.575, 0.26), "OF_matte", "#e0a94a", depth=0.0005)
    m.box((0.62, 0.015, 0.1), (0, 1.012, 0.225), "OF_metal", "#8e9296", r=0.003)


@model("props")
def slide(m) -> None:
    red, yellow = "#b83a30", "#d9a52c"
    sweep = [(1.5, 0.16), (1.25, 0.18), (0.95, 0.32), (0.3, 0.83), (-0.4, 1.38), (-0.95, 1.82), (-1.15, 1.93), (-1.3, 1.95)]
    path = kit.smooth_path([(0, y, z) for z, y in sweep], 5)
    sections = []
    for p in path:
        w, h = 0.27, 0.17
        outline = [(-w - 0.035, h), (-w, h), (-w + 0.015, 0.05), (-w + 0.07, 0.0), (w - 0.07, 0.0), (w - 0.015, 0.05), (w, h), (w + 0.035, h),
                   (w + 0.022, 0.035), (w - 0.06, -0.022), (-w + 0.06, -0.022), (-w - 0.022, 0.035)]
        sections.append([(x, p.y + y, p.z) for x, y in outline])
    m.loft(sections, mat="OF_gloss", color=yellow, sharp=50)
    m.box((0.68, 0.05, 0.6), (0, 1.93, -1.5), "OF_satin", red, r=0.01)
    for x in (-0.33, 0.33):
        for z in (-1.76, -1.24):
            m.tube([(x, 0, z), (x, 1.93 if z > -1.5 else 2.6, z)], 0.022, "OF_satin", red)
            m.cyl(0.05, 0.012, (x, 0.006, z), "OF_satin", DARK)
        m.tube([(x, 2.6, -1.76), (x, 2.66, -1.5), (x, 2.45, -1.24), (x, 2.05, -1.1)], 0.02, "OF_satin", red, smooth=6)
        m.tube([(x, 2.3, -1.76), (x, 2.3, -1.22)], 0.014, "OF_satin", red)
        m.tube([(x, 0.95, -1.24), (x, 0.86, 0.25)], 0.016, "OF_satin", red)
        m.tube([(x, 0, 0.25), (x, 0.86, 0.25)], 0.02, "OF_satin", red)
        m.tube([(x, 0.02, -2.15), (x, 1.93, -1.78)], 0.022, "OF_satin", red)
    for k in range(8):
        t = (k + 0.6) / 8
        m.box((0.64, 0.02, 0.085), (0, 0.02 + 1.9 * t, -2.15 + 0.37 * t), "OF_metal", "#9da2a8", r=0.004)


@model("props")
def ball_pit(m) -> None:
    for side in (-1, 1):
        m.box((2.0, 0.42, 0.16), (0, 0.21, side * 0.92), "OF_leather", "#4a3a78", r=0.05, seg=4)
        m.box((0.16, 0.42, 1.7), (side * 0.92, 0.21, 0), "OF_leather", "#57478c", r=0.05, seg=4)
    m.box((1.7, 0.03, 1.7), (0, 0.015, 0), "OF_leather", "#3a2f5c", r=0.0)
    tones = ("#c23b3b", "#d9a92e", "#2c62ad", "#2f9560", "#d8d6cf", "#c9628e")
    for layer in range(2):
        count = 13
        for i in range(count):
            for j in range(count):
                x = -0.79 + 1.58 * (i + 0.5 * (j % 2) * 0.9) / (count - 0.5)
                z = -0.79 + 1.58 * j / (count - 1)
                y = 0.27 + 0.075 * layer + m.random.uniform(-0.02, 0.03)
                if layer == 0 and m.random.random() < 0.75:
                    continue
                if abs(x) < 0.8:
                    m.ball(0.062, (x + m.random.uniform(-0.015, 0.015), y, z + m.random.uniform(-0.012, 0.012)), "OF_gloss", m.random.choice(tones), seg=9)


def tuck(m, size, at, tone: str, rot=(0, 0, 0)) -> None:
    """Matelas capitonné : passepoil et boutons."""
    w, h, d = size
    with m.push(at, rot):
        m.cushion((w, h, d), (0, 0, 0), "OF_fabric", tone, puff=0.0, n=9, square=14)
        for y in (-h * 0.4, h * 0.4):
            corner = 0.11
            loop = [(-w / 2 + corner, y, d / 2), (w / 2 - corner, y, d / 2), (w / 2, y, d / 2 - corner), (w / 2, y, -d / 2 + corner),
                    (w / 2 - corner, y, -d / 2), (-w / 2 + corner, y, -d / 2), (-w / 2, y, -d / 2 + corner), (-w / 2, y, d / 2 - corner)]
            m.tube([(x * 0.975, yy, z * 0.975) for x, yy, z in loop], 0.007, "OF_fabric", shade(tone, 0.72), seg=6, closed=True)
        for i in range(5):
            for j in range(3):
                m.cyl(0.011, 0.006, (w * (i - 2) * 0.19, h * 0.5, d * (j - 1) * 0.3), "OF_fabric", shade(tone, 0.68), seg=10)


@model("props")
def mattress_stack(m) -> None:
    tones = ("#dcd8ce", "#c3ccd6", "#d8c6c4", "#e2dfd6", "#cbd3c8", "#d5dae0")
    for k, tone in enumerate(tones):
        tuck(m, (1.9, 0.235, 1.4), (0.015 * (-1) ** k, 0.12 + 0.243 * k, 0.01 * (k % 3)), tone, (0, (-4, 1, 4, -1, 3, -2)[k], 0))


@model("props")
def mattress(m) -> None:
    tuck(m, (1.9, 0.16, 0.88), (0, 0.082, 0), "#b7a98b")
    m.cushion((0.35, 0.13, 0.56), (-0.66, 0.215, 0.03), "OF_fabric", "#cfc7b2", rot=(0, 8, 3), puff=0.5, n=10, square=4)
    m.grid(1.15, 0.92, lambda u, v: 0.172 + 0.02 * abs(noise.noise(Vector((u * 2.2, v * 2.6, 1.0)))) + 0.018 * abs(noise.noise(Vector((u * 5, v * 4, 4.0))))
           - (0.12 * max(0, abs(v) - 0.9) * 10 * 0.9), (0.28, 0, 0.02), "OF_fabric", "#6f6a55", 24, 0.01, rot=(0, -4, 0))


@model("props")
def bunk_bed(m) -> None:
    olive = "#5a6146"
    for x in (-0.43, 0.43):
        for z in (-0.98, 0.98):
            m.tube([(x, 0, z), (x, 1.92, z)], 0.024, "OF_satin", olive, seg=14)
            m.cyl(0.03, 0.03, (x, 0.015, z), "OF_rubber", BLACK)
            m.ball(0.026, (x, 1.925, z), "OF_satin", olive, seg=14)
        for y in (0.34, 1.44):
            m.box((0.03, 0.05, 1.94), (x, y, 0), "OF_satin", olive, r=0.004)
        m.tube([(x, 1.78, -0.98), (x, 1.78, 0.35), (x, 1.5, 0.42)], 0.013, "OF_satin", olive, smooth=4)
    for z in (-0.98, 0.98):
        for y in (0.34, 0.75, 1.44, 1.8):
            m.tube([(-0.43, y, z), (0.43, y, z)], 0.015, "OF_satin", olive)
    for k in range(5):
        m.tube([(-0.41, 0.3 + 0.28 * k, 0.98 if k < 0 else 0.62), (-0.41, 0.3 + 0.28 * k, 0.94)], 0.012, "OF_satin", olive)
    m.tube([(-0.41, 0.0, 0.62), (-0.41, 1.75, 0.62)], 0.015, "OF_satin", olive)
    for level, y in enumerate((0.34, 1.44)):
        for k in range(12):
            m.box((0.84, 0.01, 0.05), (0, y + 0.012, -0.88 + 0.16 * k), "OF_metal", "#7f858b", r=0.0)
        tuck(m, (1.92, 0.13, 0.82), (0, y + 0.085, 0), "#b9b39c", (0, 90, 0))
        m.cushion((0.5, 0.12, 0.33), (0, y + 0.2, -0.74), "OF_fabric", "#d9d4c4", puff=0.45, n=9, square=4)
        m.grid(0.94, 1.3, lambda u, v, s=level: 0.158 + 0.012 * abs(noise.noise(Vector((u * 2, v * 3, 2.0 + s)))) - 0.07 * max(0.0, abs(u) - 0.86) * 7,
               (0, y, 0.28), "OF_fabric", ("#5d6650", "#6b5a48")[level], 20, 0.012)


@model("props")
def canned_food(m) -> None:
    for x in (-0.58, 0.58):
        for z in (-0.18, 0.18):
            m.box((0.035, 1.8, 0.035), (x, 0.9, z), "OF_metal", "#7f858b", r=0.003)
    for k in range(5):
        m.box((1.18, 0.022, 0.4), (0, 0.06 + 0.42 * k, 0), "OF_metal", "#8b9197", r=0.004)
    tones = ("#a8322a", "#2f5f8f", "#c9812c", "#3f7a48", "#d8cfae", "#6d3a5a")
    for k in range(4):
        y = 0.071 + 0.42 * k
        x = -0.5
        while x < 0.52:
            tone = m.random.choice(tones)
            stack = 1 + (m.random.random() < 0.6)
            for z, stack in ((-0.07, 1), (0.07, stack)):
                for level in range(stack):
                    m.lathe([(0.046, 0.0), (0.047, 0.006), (0.045, 0.012), (0.045, 0.118), (0.047, 0.124), (0.046, 0.13), (0.043, 0.125), (0, 0.125)],
                            (x, y + 0.13 * level, z), "OF_metal", "#c9cdd1", seg=12)
                    m.cyl(0.0456, 0.1, (x, y + 0.13 * level + 0.065, z), "OF_satin", tone, bevel=0, seg=12, caps=False)
                    m.cyl(0.0459, 0.03, (x, y + 0.13 * level + 0.07, z), "OF_satin", "#ece6d2", bevel=0, seg=12, caps=False)
            x += 0.1 + 0.012 * m.random.random()


@model("props")
def aquarium(m) -> None:
    m.box((2.05, 0.5, 0.65), (0, 0.25, 0), "OF_oak", "#4d3a2c", r=0.008)
    for x in (-0.68, 0.0, 0.68):
        m.box((0.66, 0.42, 0.018), (x, 0.25, 0.328), "OF_oak", "#5b4535", r=0.004)
        m.box((0.12, 0.012, 0.018), (x, 0.42, 0.342), "OF_metal", STEEL, r=0.004)
    m.box((2.03, 0.02, 0.63), (0, 0.51, 0), "OF_satin", BLACK, r=0.003)
    m.grid(1.96, 0.56, lambda u, v: 0.56 + 0.03 * noise.noise(Vector((u * 4, v * 2, 0))) + 0.02 * u, mat="OF_matte", color="#c8b48a", n=24)
    m.box((1.96, 1.08, 0.004), (0, 1.07, -0.285), "OF_glow", "#123c55", r=0.0)
    for k in range(9):
        x = -0.85 + 0.21 * k + m.random.uniform(-0.05, 0.05)
        size = m.random.uniform(0.06, 0.17)
        m.ball((size * 1.4, size, size), (x, 0.58, m.random.uniform(-0.17, 0.12)), "OF_matte", m.random.choice(("#5d6063", "#77706a", "#4a4e54")), seg=12,
               deform=lambda p: p * (1 + 0.3 * noise.noise(p * 5)))
    for k in range(26):
        x, z = m.random.uniform(-0.92, 0.92), m.random.uniform(-0.23, 0.1)
        h = m.random.uniform(0.25, 0.75)
        sway = m.random.uniform(-0.08, 0.08)
        m.tube([(x, 0.56, z), (x + sway, 0.56 + h * 0.5, z), (x - sway * 0.5, 0.56 + h, z)], 0.012, "OF_satin", m.random.choice(("#3d7a43", "#5a8f3c", "#2f6a4e")), seg=4, smooth=5, r_end=0.002)
    for x, y, z, tone, face in ((-0.6, 1.0, 0.05, "#e07a2c", 1), (-0.1, 1.25, -0.05, "#e2b63a", -1), (0.4, 1.42, 0.08, "#d85a3a", 1), (0.7, 0.95, 0.0, "#4a8fd0", -1), (0.15, 0.85, 0.12, "#e8e4da", 1)):
        with m.push((x, y, z), (0, 0 if face > 0 else 180, 6)):
            m.ball((0.17, 0.09, 0.045), (0, 0, 0), "OF_gloss", tone, seg=18)
            m.extrude([(-0.07, 0.0), (-0.13, 0.05), (-0.115, 0.0), (-0.13, -0.05)], 0.004, mat="OF_satin", color=shade(tone, 1.15), r=0.0)
            m.extrude([(-0.04, 0.035), (0.03, 0.04), (-0.02, 0.075)], 0.004, mat="OF_satin", color=shade(tone, 1.15), r=0.0)
            m.box((0.012, 0.075, 0.044), (0.03, 0, 0), "OF_gloss", "#f2f0ea", r=0.004)
            for side in (-1, 1):
                m.ball(0.0065, (0.06, 0.01, side * 0.017), "OF_gloss", "#0b0b0c", seg=8)
    m.box((1.97, 1.0, 0.57), (0, 1.03, 0), "OF_water", "#4f9fb8", r=0.0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((0.014, 1.16, 0.014), (sx * 0.993, 1.1, sz * 0.293), "OF_satin", BLACK, r=0.002)
    m.box((2.02, 0.09, 0.62), (0, 1.69, 0), "OF_satin", BLACK, r=0.01)
    m.box((1.7, 0.004, 0.2), (0, 1.643, 0), "OF_glow", "#dff4ff", r=0.0)


@model("props")
def kayak(m) -> None:
    sections = []
    for k in range(25):
        t = -1 + 2 * k / 24
        half = 0.3 * (1 - abs(t) ** 2.4) + 0.006
        rise = 0.12 * abs(t) ** 3
        deep = 0.13 * (1 - abs(t) ** 4) + 0.008
        ring = []
        for j in range(20):
            a = 2 * math.pi * j / 20
            c, s = math.cos(a), math.sin(a)
            ring.append((half * math.copysign(abs(c) ** 0.8, c), 0.145 + rise + (deep * s if s < 0 else 0.095 * s * (1 - 0.35 * abs(t))), 1.6 * t))
        sections.append(ring)
    m.loft(sections, mat="Paint_gloss", color="#ececec", sharp=60)
    m.ball((0.4, 0.1, 0.78), (0, 0.232, 0.03), "OF_matte", "#141517", seg=28)
    rim = [(0.215 * math.cos(a), 0.25 + 0.012 * math.cos(2 * a), 0.03 + 0.4 * math.sin(a)) for a in (2 * math.pi * k / 28 for k in range(28))]
    m.tube(rim, 0.015, "OF_rubber", BLACK, closed=True)
    m.cushion((0.32, 0.05, 0.3), (0, 0.255, -0.02), "OF_leather", "#26282c", puff=0.2)
    m.cushion((0.3, 0.05, 0.2), (0, 0.33, -0.23), "OF_leather", "#26282c", rot=(72, 0, 0), puff=0.2)
    for z in (0.85, -0.85):
        m.cyl(0.085, 0.022, (0, 0.243, z), "OF_rubber", BLACK, bevel=0.007)
    for z in (0.62, -0.62):
        m.tube([(-0.2, 0.225, z), (0, 0.255, z * 1.18), (0.2, 0.225, z)], 0.0045, "OF_rubber", "#c23b3b", seg=6, smooth=6)
    m.tube([(0.24, 0.28, -1.05), (0.24, 0.28, 1.05)], 0.0145, "OF_metal", "#c9cdd1")
    for z in (-1.2, 1.2):
        m.ball((0.03, 0.17, 0.44), (0.24, 0.28, z), "OF_gloss", "#1c1d20", rot=(0, 0, 20), seg=18)


@model("props")
def fireplace(m) -> None:
    # Vraies briques posées une à une, foyer noirci, manteau en chêne.
    tones = ("#8a4a38", "#7a3f32", "#96553f", "#6f3a30", "#9a5f48")
    m.box((1.36, 0.96, 0.4), (0, 0.48, -0.03), "OF_matte", "#8d8578", r=0.0)
    for row in range(13):
        y = 0.037 + 0.074 * row
        for k in range(8):
            x = -0.735 + 0.21 * k + (0.105 if row % 2 else 0)
            left, right = max(x - 0.1, -0.7), min(x + 0.1, 0.7)
            if right - left < 0.03:
                continue
            for a, b in ((left, min(right, -0.45)), (max(left, 0.45), right)) if y < 0.68 else ((left, right),):
                if b - a > 0.02:
                    m.box((b - a - 0.008, 0.066, 0.1), ((a + b) / 2, y, 0.2 + m.random.uniform(-0.003, 0.003)), "OF_matte", m.random.choice(tones), r=0.004, seg=1)
        for side in (-1, 1):
            for k in range(2):
                m.box((0.05, 0.066, 0.2), (side * 0.678, y, -0.14 + 0.21 * k), "OF_matte", m.random.choice(tones), r=0.004, seg=1)
    m.box((0.9, 0.63, 0.02), (0, 0.36, -0.1 + 0.27), "OF_matte", "#0e0c0b", r=0.0)
    m.box((0.96, 0.05, 0.02), (0, 0.7, 0.257), "OF_metal", "#24262a", r=0.003)
    m.box((1.56, 0.07, 0.56), (0, 1.005, 0.01), "OF_oak", "#7b5337", r=0.01, seg=3)
    m.box((1.5, 0.035, 0.72), (0, 0.0175, 0.12), "OF_marble", "#6b6a6a", r=0.005)
    for k, (x, z, turn) in enumerate(((-0.14, 0.3, 70), (0.14, 0.31, 110), (0.0, 0.3, 90))):
        m.cyl(0.042, 0.5, (x * 0.3, 0.11 + 0.065 * (k == 2), z), "OF_planks", "#6b5038", rot=(0, (12, -14, 3)[k], 90), seg=14)
        m.cyl(0.035, 0.504, (x * 0.3, 0.11 + 0.065 * (k == 2), z), "OF_matte", "#caa77a", rot=(0, (12, -14, 3)[k], 90), seg=14, bevel=0)
    for x in (-0.3, 0.3):
        m.tube([(x, 0.04, 0.25), (x, 0.07, 0.38), (x, 0.2, 0.42), (x, 0.24, 0.4)], 0.011, "OF_metal", "#24262a", smooth=5)
    flames(m, (0, 0.17, 0.29), 0.3, 0.36)
    m.scan("concrete_cat_statue", (0.52, 1.04, 0.0), rot=(0, -20, 0), size=(0, 0.22, 0), tris=1200)
    m.scan("brass_goblets", (-0.48, 1.04, 0.0), size=(0, 0.2, 0), tris=1800)


def flames(m, at, width: float, height: float) -> None:
    """Langues de feu : lames tordues, du rouge dehors au jaune pâle au cœur."""
    with m.push(at):
        for k in range(15):
            x = m.random.uniform(-1, 1)
            h = height * (1 - 0.55 * abs(x)) * m.random.uniform(0.55, 1.0)
            tone = ("#c23a0c", "#f0701a", "#ffb03a", "#ffe08a")[min(3, int(4 * (1 - abs(x)) * m.random.uniform(0.6, 1.1)))]
            sway = m.random.uniform(-0.05, 0.05)
            z = m.random.uniform(-0.05, 0.05)
            m.tube([(x * width, 0, z), (x * width + sway, h * 0.35, z), (x * width * 0.7 - sway, h * 0.7, z), (x * width * 0.6 + sway * 0.6, h, z)], 0.03 * width / 0.3,
                   "OF_glow", tone, seg=7, smooth=5, r_end=0.001)


@model("props")
def fountain_indoor(m) -> None:
    stone = "#d9d2c4"
    m.lathe([(0, 0), (1.0, 0), (1.0, 0.04), (0.95, 0.07), (0.94, 0.3), (0.985, 0.35), (1.0, 0.4), (0.97, 0.43), (0.88, 0.43), (0.85, 0.4), (0.85, 0.1), (0, 0.1)], mat="OF_marble", color=stone, seg=64)
    m.lathe([(0.85, 0.362), (0.6, 0.358), (0.3, 0.363), (0, 0.36)], mat="OF_water", color="#7fc0cc", seg=48)
    m.lathe([(0.2, 0.1), (0.2, 0.42), (0.13, 0.48), (0.1, 0.6), (0.13, 0.78), (0.1, 0.9), (0.15, 0.95), (0.46, 1.06), (0.5, 1.12), (0.48, 1.14), (0.44, 1.1), (0.1, 1.04), (0.07, 1.1),
             (0.055, 1.22), (0.08, 1.3), (0.07, 1.36), (0, 1.36)], mat="OF_marble", color=stone, seg=48)
    m.lathe([(0.46, 1.118), (0, 1.115)], mat="OF_water", color="#7fc0cc", seg=40)
    m.scan("bronze_whale_statue", (0, 1.34, 0), size=(0, 0.42, 0), tris=2600)
    for k in range(16):
        a = 2 * math.pi * k / 16
        c, s = math.cos(a), math.sin(a)
        m.tube([(0.48 * c, 1.13, 0.48 * s), (0.56 * c, 1.1, 0.56 * s), (0.62 * c, 0.8, 0.62 * s), (0.64 * c, 0.37, 0.64 * s)], 0.007, "OF_water", "#cfeaf0", seg=5, smooth=5)


@model("props")
def statue_ai(m) -> None:
    m.box((0.8, 0.07, 0.8), (0, 0.035, 0), "OF_marble", "#55565a", r=0.006)
    m.box((0.64, 0.82, 0.64), (0, 0.48, 0), "OF_marble", "#e6e0d6", r=0.006)
    m.box((0.76, 0.06, 0.76), (0, 0.92, 0), "OF_marble", "#e6e0d6", r=0.014, seg=3)
    m.box((0.42, 0.2, 0.012), (0, 0.55, 0.325), "OF_brass", "#c9a050", r=0.004)
    m.text("NOTRE CTO", 0.062, (0, 0.575, 0.332), "OF_matte", "#2a2016", depth=0.0008)
    m.text("(v7, quantifie)", 0.03, (0, 0.5, 0.332), "OF_matte", "#2a2016", depth=0.0008)
    m.scan("marble_bust_01", (0, 0.95, 0), rot=(0, 15, 0), size=(0, 0.98, 0), tris=9000)
    # Lunettes de mégastar posées sur le nez du buste.
    with m.push((0.016, 1.69, 0.262)):
        for side in (-1, 1):
            m.box((0.125, 0.07, 0.014), (side * 0.072, 0, 0), "OF_gloss", "#0c0c0e", r=0.012, seg=3)
            m.box((0.1, 0.012, 0.002), (side * 0.072, 0.004, 0.0085), "OF_glow", "#ff3f38", r=0.0)
            m.box((0.012, 0.014, 0.19), (side * 0.134, 0.016, -0.09), "OF_gloss", "#0c0c0e", r=0.003)
        m.box((0.03, 0.014, 0.012), (0, 0.016, 0), "OF_gloss", "#0c0c0e", r=0.003)


@model("props")
def boarded_window(m) -> None:
    m.grounded = False
    m.box((1.2, 1.5, 0.02), (0, 0.75, 0), "OF_matte", "#0f0e0d", r=0.0)
    for y in (0.0, 1.5):
        m.box((1.3, 0.07, 0.06), (0, y, 0.01), "OF_planks", "#9a8d78", r=0.004)
    for x in (-0.61, 0.61):
        m.box((0.07, 1.5, 0.06), (x, 0.75, 0.01), "OF_planks", "#9a8d78", r=0.004, grain="y")
    for w, h, x, y, z, turn, tone in ((1.42, 0.2, 0, 0.28, 0.055, -3, "#d2bfa0"), (1.38, 0.18, 0.03, 0.74, 0.055, 2, "#b8a486"), (1.44, 0.21, -0.02, 1.2, 0.055, -1.5, "#d8c8ac"),
                                      (1.78, 0.17, 0, 0.75, 0.09, 38, "#a08c70")):
        with m.push((x, y, z), (0, 0, turn)):
            m.box((w, h, 0.03), (0, 0, 0), "OF_planks", tone, r=0.004)
            for sx in (-1, 1):
                for sy in (-0.28, 0.28):
                    m.cyl(0.0065, 0.004, (sx * (w / 2 - 0.09), h * sy, 0.0165), "OF_rust", "#8a6a55", axis="z", seg=8)
