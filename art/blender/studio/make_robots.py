"""Robots RoboFab en pièces détachées : chaque pièce a son origine là où elle se
fixe. Le jeu les remonte d'après `data/blueprints.json` (établi et rue)."""

from __future__ import annotations

import math

from registry import model
from robot_parts import (ALU, DARK, EYES, GOLD, GRAPHITE, PAINT, STEEL, TRIM, WHITE, bolts, hand, hull, joint, piston,
                         smooth_hull, wires)


def part(make):
    def run(m):
        m.grounded = False
        make(m)
    run.__name__ = make.__name__
    return model("robots")(run)


# --- Pièces communes ----------------------------------------------------------

def _battery(m, tone: str, label: str, band: str) -> None:
    """Pack 0,11 × 0,05 × 0,16, posé à plat."""
    m.box((0.11, 0.05, 0.16), (0, 0.025, 0), "OF_satin", tone, r=0.006, seg=3)
    m.box((0.1115, 0.018, 0.1615), (0, 0.025, 0), "OF_satin", band, r=0.005)
    m.text(label, 0.018, (0, 0.0505, 0.02), "OF_satin", "#f2f2f2", rot=(-90, 0, 0), depth=0.0003)
    m.text("NE PAS LÉCHER", 0.0085, (0, 0.0505, 0.046), "OF_satin", "#ffd23a", rot=(-90, 0, 0), depth=0.0003)
    for k in range(4):
        m.led((-0.03 + 0.012 * k, 0.036, 0.0805), "#3ddc84" if k < 3 else "#ffb020", 0.005)
    m.box((0.034, 0.016, 0.014), (0, 0.03, -0.084), "OF_satin", "#e0a52a", r=0.002)
    m.tube([(-0.04, 0.048, -0.03), (-0.02, 0.066, -0.03), (0.02, 0.066, -0.03), (0.04, 0.048, -0.03)], 0.004, "OF_fabric", "#c9402f", seg=8, smooth=4)


@part
def battery_pack(m):
    _battery(m, "#25282d", "48 V · 20 Ah", "#3a6fb0")


@part
def battery_pack_cheap(m):
    _battery(m, "#b7b09c", "9999 Ah*", "#d0552a")
    m.box((0.05, 0.0006, 0.03), (0.02, 0.0508, -0.05), "OF_cardboard", "#d9b98a", r=0.0, rot=(0, 12, 0))


@part
def brain_module(m):
    """Le cerveau : carte porteuse, dissipateur, ventilateur, connecteur."""
    m.box((0.1, 0.0018, 0.09), (0, 0.004, 0), "OF_gloss", "#14304a", r=0.0)
    for x in (-0.045, 0.045):
        for z in (-0.04, 0.04):
            m.cyl(0.003, 0.006, (x, 0.003, z), "OF_brass", GOLD, seg=10, bevel=0.0004)
    m.box((0.07, 0.006, 0.06), (0, 0.0085, 0.002), "OF_metal", "#3a3e45", r=0.001)
    for k in range(13):
        m.box((0.0022, 0.02, 0.06), (-0.033 + 0.0055 * k, 0.021, 0.002), "OF_metal", "#4a4f57", r=0.0)
    m.cyl(0.022, 0.006, (0, 0.033, 0.002), "OF_satin", DARK, seg=24)
    for k in range(7):
        a = 2 * math.pi * k / 7
        m.box((0.015, 0.0012, 0.008), (0.012 * math.cos(a), 0.0368, 0.002 + 0.012 * math.sin(a)), "OF_satin", "#3a3d43", rot=(18, -math.degrees(a), 0), r=0.0)
    m.cyl(0.006, 0.0075, (0, 0.034, 0.002), "OF_satin", "#c9ccd0", seg=16)
    for k, w in enumerate((0.016, 0.016, 0.02)):
        m.box((w, 0.012, 0.014), (-0.03 + 0.027 * k, 0.011, 0.043), "OF_metal", STEEL, r=0.0008)
        m.box((w * 0.75, 0.007, 0.001), (-0.03 + 0.027 * k, 0.011, 0.0502), "OF_matte", "#08090a", r=0.0)
    m.text("CERVEAU", 0.0085, (0, 0.0052, -0.036), "OF_satin", "#e8eaec", rot=(-90, 0, 0), depth=0.0002)
    m.led((0.042, 0.0052, 0.03), "#59f0ff", 0.004)


@part
def signal_cable(m):
    """Nappe et fiche verrouillée : le « nerf » du robot (enfichage vers −y)."""
    m.box((0.03, 0.013, 0.013), (0, 0.0065, 0), "OF_satin", "#17181b", r=0.0015)
    m.box((0.01, 0.01, 0.004), (0, 0.009, 0.008), "OF_satin", "#e0a52a", r=0.001)
    wires(m, [(0, 0.013, 0), (0, 0.036, -0.004), (0.006, 0.05, -0.03), (0.016, 0.03, -0.058)], ("#c9402f", "#1a1b1e", "#e0a52a"), 0.0028, 0.0065)
    m.torus(0.0125, 0.002, (0, 0.034, -0.003), "OF_satin", "#c9ccd0", seg=14)


@part
def robot_stand(m):
    """Support d'atelier : semelle, colonne et berceau en V (haut à y = 0)."""
    m.box((0.5, 0.024, 0.36), (0, -0.988, 0), "OF_metal", "#3a3e45", r=0.006)
    for x in (-0.2, 0.2):
        for z in (-0.13, 0.13):
            m.cyl(0.02, 0.018, (x, -0.991, z), "OF_rubber", "#101113", seg=16)
    m.box((0.05, 0.96, 0.05), (0, -0.496, -0.12), "OF_metal", "#d98a1f", r=0.006)
    m.box((0.05, 0.05, 0.14), (0, -0.03, -0.06), "OF_metal", "#d98a1f", r=0.006)
    m.box((0.12, 0.012, 0.09), (0, -0.006, 0), "OF_rubber", "#1a1b1e", r=0.004)
    bolts(m, [(x, -0.975, z) for x in (-0.05, 0.05) for z in (-0.16, -0.08)], 0.008)


# --- Aspi-Rateur ----------------------------------------------------------------

@part
def aspi_base(m):
    m.lathe([(0.0, 0.014), (0.215, 0.014), (0.232, 0.022), (0.236, 0.034), (0.236, 0.058), (0.228, 0.064), (0.222, 0.064), (0.222, 0.03), (0.0, 0.03)], (0, 0, 0), "OF_satin", GRAPHITE, seg=56)
    m.lathe([(0.236, 0.03), (0.243, 0.034), (0.243, 0.052), (0.236, 0.056)], (0, 0, 0), "OF_rubber", "#111214", seg=56)
    for s in (-1, 1):
        m.cyl(0.034, 0.022, (s * 0.128, 0.034, 0.0), "OF_rubber", "#141517", axis="x", seg=28)
        for k in range(14):
            a = 2 * math.pi * k / 14
            m.box((0.0225, 0.005, 0.006), (s * 0.128, 0.034 + 0.034 * math.cos(a), 0.034 * math.sin(a)), "OF_rubber", "#1f2023", rot=(math.degrees(a), 0, 0), r=0.001, seg=1)
        m.cyl(0.019, 0.026, (s * 0.128, 0.034, 0), "OF_metal", ALU, axis="x", seg=20)
        m.box((0.04, 0.026, 0.05), (s * 0.095, 0.044, 0), "OF_satin", DARK, r=0.004)
        m.cyl(0.014, 0.01, (s * 0.15, 0.018, 0.15), "OF_satin", "#e0a52a", seg=16)
        for k in range(3):
            a = 2 * math.pi * k / 3 + s
            m.tube([(s * 0.15, 0.012, 0.15), (s * 0.15 + 0.06 * math.cos(a), 0.004, 0.15 + 0.06 * math.sin(a))], 0.0022, "OF_fabric", "#2f3238", seg=6)
    m.cyl(0.016, 0.024, (0, 0.012, 0.19), "OF_rubber", "#1a1b1e", axis="x", seg=18)
    m.box((0.21, 0.03, 0.07), (0, 0.044, 0.1), "OF_satin", DARK, r=0.004)
    m.box((0.16, 0.034, 0.085), (0, 0.046, -0.155), "OF_glass_dark", "#4a5058", r=0.008)
    m.box((0.12, 0.012, 0.05), (0, 0.036, -0.155), "OF_fabric", "#6b645a", r=0.005)
    m.box((0.13, 0.004, 0.17), (0, 0.032, -0.02), "OF_metal", "#6d7278", r=0.001)
    bolts(m, [(x, 0.064, z) for x, z in ((0.17, 0.12), (-0.17, 0.12), (0.17, -0.12), (-0.17, -0.12))], 0.005)


@part
def aspi_brush(m):
    """Rouleau-brosse et son moteur."""
    m.cyl(0.012, 0.19, (0, 0.012, 0), "OF_satin", "#c9402f", axis="x", seg=16)
    for k in range(5):
        path = []
        for j in range(9):
            a = 2 * math.pi * k / 5 + j * 0.3
            path.append((-0.09 + 0.0225 * j, 0.012 + 0.017 * math.cos(a), 0.017 * math.sin(a)))
        m.tube(path, 0.004, "OF_fabric", "#26282c" if k % 2 else "#e0a52a", seg=6)
    m.box((0.04, 0.03, 0.036), (0.072, 0.024, -0.026), "OF_satin", GRAPHITE, r=0.004)
    m.cyl(0.013, 0.03, (0.035, 0.024, -0.026), "OF_metal", STEEL, axis="x", seg=18)


@part
def aspi_lidar(m):
    m.cyl(0.045, 0.01, (0, 0.005, 0), "OF_satin", DARK, seg=32)
    m.cyl(0.034, 0.022, (0, 0.02, 0), "OF_glass_dark", "#15171a", seg=32)
    m.box((0.026, 0.008, 0.002), (0, 0.021, 0.034), "OF_glow", EYES, r=0.0)
    m.cyl(0.04, 0.008, (0, 0.035, 0), PAINT, WHITE, seg=32, bevel=0.003)
    m.cyl(0.013, 0.003, (0, 0.0395, 0), "OF_glow", EYES, seg=20, bevel=0.0005)


@part
def aspi_cover(m):
    m.lathe([(0.234, 0.0), (0.236, 0.008), (0.23, 0.02), (0.21, 0.028), (0.16, 0.034), (0.06, 0.036), (0.058, 0.033), (0.058, 0.026), (0.2, 0.018), (0.226, 0.0)], (0, 0, 0), PAINT, WHITE, seg=64)
    m.lathe([(0.2, 0.0297), (0.2012, 0.0306), (0.2024, 0.0296)], (0, 0, 0), "OF_satin", "#3a3d42", seg=64)
    m.text("ASPI-RATEUR", 0.017, (0, 0.0346, 0.105), "OF_satin", "#2a2c30", rot=(-88, 0, 0), depth=0.0003)
    m.box((0.085, 0.007, 0.003), (0, 0.0135, 0.2335), "OF_glow", EYES, rot=(-20, 0, 0), r=0.001)
    for s, tone in ((-1, "#c9402f"), (1, "#3ddc84")):
        m.cyl(0.011, 0.003, (s * 0.024, 0.0363, 0.082), "OF_satin", tone, seg=20, bevel=0.001)
    for s in (-1, 1):
        m.ball((0.018, 0.003, 0.018), (s * 0.05, 0.0352, 0.14), "OF_matte", "#17181a", seg=14)


# --- Pioupiou-Drone ---------------------------------------------------------------

DRONE_TIPS = [(0.27, 0.25), (-0.27, 0.25), (0.27, -0.25), (-0.27, -0.25)]


@part
def drone_frame(m):
    for y, tone in ((0.0, "#1b1c1f"), (0.05, "#222428")):
        m.box((0.15, 0.004, 0.25), (0, y, 0), "OF_gloss", tone, r=0.0015)
    for x in (-0.06, 0.06):
        for z in (-0.1, 0.0, 0.1):
            m.cyl(0.005, 0.048, (x, 0.025, z), "OF_metal", "#d0552a", seg=12, bevel=0.0008)
    for x, z in DRONE_TIPS:
        a = math.degrees(math.atan2(x, z))
        length = math.hypot(x, z)
        with m.push((0, 0.025, 0), (0, a, 0)):
            m.tube([(0, 0, 0.05), (0, 0, length - 0.02)], 0.0125, "OF_gloss", "#1b1c1f", seg=16)
            m.box((0.036, 0.034, 0.03), (0, 0, 0.09), "OF_metal", ALU, r=0.004)
            m.cyl(0.03, 0.012, (0, 0, length), "OF_satin", GRAPHITE, seg=24)
            m.tube([(0.008, 0.012, 0.08), (0.008, 0.014, length * 0.6), (0.004, 0.012, length - 0.02)], 0.0025, "OF_rubber", "#c9402f", seg=6)
            m.led((0, -0.0005, length + 0.031), "#ff4a3a" if z < 0 else "#3ddc84", 0.007)
    for s in (-1, 1):
        for z in (-0.07, 0.07):
            m.tube([(s * 0.05, 0.0, z), (s * 0.1, -0.09, z), (s * 0.11, -0.13, z)], 0.006, "OF_gloss", "#1b1c1f", seg=10, smooth=3)
        m.tube([(s * 0.11, -0.13, -0.13), (s * 0.11, -0.13, 0.13)], 0.0075, "OF_gloss", "#1b1c1f", seg=12)
        for z in (-0.13, 0.13):
            m.ball(0.0095, (s * 0.11, -0.13, z), "OF_rubber", "#e0a52a", seg=12)
    m.box((0.05, 0.012, 0.05), (0, 0.058, 0.09), "OF_satin", DARK, r=0.003)


@part
def drone_motor(m):
    m.cyl(0.024, 0.006, (0, 0.003, 0), "OF_metal", ALU, seg=24)
    m.cyl(0.0185, 0.014, (0, 0.012, 0), "OF_brass", "#b5672f", seg=18, bevel=0.0005)
    m.cyl(0.0235, 0.016, (0, 0.022, 0), "OF_metal", "#c9402f", seg=28, bevel=0.002)
    for k in range(8):
        a = math.pi / 4 * k
        m.box((0.006, 0.0008, 0.012), (0.014 * math.cos(a), 0.0302, 0.014 * math.sin(a)), "OF_matte", "#0c0d0e", rot=(0, 90 - math.degrees(a), 0), r=0.0)
    m.cyl(0.004, 0.016, (0, 0.036, 0), "OF_chrome", STEEL, seg=12)


@part
def drone_prop(m):
    """Hélice tripale : vrillée, moyeu et écrou."""
    m.cyl(0.013, 0.012, (0, 0.004, 0), "OF_satin", DARK, seg=20)
    m.lathe([(0.0085, 0.01), (0.0085, 0.015), (0.004, 0.02), (0.0, 0.021)], (0, 0, 0), "OF_metal", "#e0a52a", seg=6, sharp=20)
    for k in range(3):
        with m.push((0, 0.004, 0), (0, 120 * k, 0)):
            rows = []
            for j in range(11):
                t = j / 10
                x = 0.01 + 0.15 * t
                chord = 0.036 * (math.sin(math.pi * min(1.0, 0.24 + 0.82 * t)) ** 0.7) + 0.004
                twist = math.radians(26 - 18 * t)
                row = []
                for u, v in ((-0.5, 0), (-0.2, 0.09), (0.2, 0.08), (0.5, 0), (0.2, -0.02), (-0.2, -0.03)):
                    z, y = u * chord, v * chord * 0.7
                    row.append((x, y * math.cos(twist) - z * math.sin(twist), y * math.sin(twist) + z * math.cos(twist)))
                rows.append(row)
            m.loft(rows, (0, 0, 0), "OF_satin", "#2f3238", sharp=60)
            m.box((0.012, 0.0022, 0.022), (0.153, 0.0, 0.0), "OF_satin", "#ffb020", rot=(-8, 0, 0), r=0.0005)


@part
def drone_camera(m):
    """Nacelle : berceau, boule caméra (point d'attache en haut)."""
    m.box((0.05, 0.008, 0.05), (0, -0.004, 0), "OF_satin", DARK, r=0.002)
    for x in (-0.016, 0.016):
        for z in (-0.016, 0.016):
            m.ball((0.011, 0.014, 0.011), (x, -0.013, z), "OF_rubber", "#c9402f", seg=10)
    m.cyl(0.014, 0.012, (0, -0.024, 0), "OF_metal", ALU, seg=20)
    m.tube([(0, -0.03, 0), (0.038, -0.036, 0), (0.042, -0.062, 0)], 0.006, "OF_metal", ALU, seg=10, smooth=4)
    m.cyl(0.013, 0.012, (0.036, -0.064, 0), "OF_satin", GRAPHITE, axis="x", seg=18)
    m.ball((0.064, 0.058, 0.064), (0, -0.064, 0), PAINT, WHITE, seg=24)
    m.cyl(0.021, 0.02, (0, -0.064, 0.028), "OF_satin", DARK, axis="z", seg=24)
    m.cyl(0.015, 0.004, (0, -0.064, 0.039), "OF_glass_dark", "#182a44", axis="z", seg=20)
    m.cyl(0.005, 0.002, (0, -0.064, 0.0415), "OF_glow", EYES, axis="z", seg=12, bevel=0.0)


@part
def drone_shell(m):
    smooth_hull(m, [(-0.14, 0.05, 0.012, 0, 0.004), (-0.12, 0.125, 0.045, 0, 0.02), (-0.04, 0.16, 0.07, 0, 0.03), (0.06, 0.158, 0.066, 0, 0.028), (0.12, 0.12, 0.044, 0, 0.018), (0.15, 0.06, 0.016, 0, 0.004)], 4, axis="z", square=2.8)
    smooth_hull(m, [(0.05, 0.07, 0.02, 0, 0.052), (0.085, 0.1, 0.035, 0, 0.038), (0.125, 0.085, 0.032, 0, 0.022), (0.146, 0.05, 0.016, 0, 0.012)], 4, axis="z", mat="OF_glass_dark", color="#16181c", square=2.4)
    for s in (-1, 1):
        m.cyl(0.0125, 0.004, (s * 0.026, 0.036, 0.137), "OF_glow", EYES, rot=(66, s * 10, 0), seg=18, bevel=0.001)
        m.box((0.004, 0.012, 0.13), (s * 0.0795, 0.03, -0.01), "OF_satin", DARK, r=0.001)
    m.loft([[(-0.012, 0.012, 0.145), (0.012, 0.012, 0.145), (0.012, 0.002, 0.145), (-0.012, 0.002, 0.145)], [(-0.002, 0.004, 0.182), (0.002, 0.004, 0.182), (0.002, 0.001, 0.182), (-0.002, 0.001, 0.182)]], (0, 0, 0), "OF_satin", "#ff8a1f")
    m.text("PIOU", 0.026, (0, 0.0645, -0.045), "OF_satin", "#26282c", rot=(-90, 0, 0), depth=0.0004)


# --- Chien-Chien GPT -----------------------------------------------------------------

@part
def dog_frame(m):
    """Châssis ouvert sur le dessus : longerons, moteurs de hanche, bac."""
    m.box((0.2, 0.012, 0.5), (0, -0.055, 0), "OF_metal", "#6d7278", r=0.003)
    for s in (-1, 1):
        m.box((0.012, 0.1, 0.5), (s * 0.1, -0.01, 0), "OF_satin", GRAPHITE, r=0.004)
        for z in (-0.16, 0.0, 0.16):
            m.box((0.004, 0.05, 0.08), (s * 0.107, -0.01, z), "OF_metal", ALU, r=0.002)
        for z in (0.24, -0.24):
            joint(m, 0.052, 0.05, (s * 0.115, -0.02, z), "x")
    for z in (-0.25, 0.25):
        m.box((0.2, 0.1, 0.014), (0, -0.01, z), "OF_satin", GRAPHITE, r=0.004)
    joint(m, 0.034, 0.05, (0, 0.025, 0.275), "x")
    m.box((0.06, 0.05, 0.04), (0, 0.0, 0.262), "OF_metal", ALU, r=0.004)
    m.tube([(0, 0.01, -0.255), (0, 0.05, -0.31), (0, 0.11, -0.35), (0, 0.16, -0.355)], 0.012, "OF_rubber", "#1a1b1e", seg=12, smooth=4)
    m.ball(0.017, (0, 0.165, -0.355), "OF_glow", "#ff6a3a", seg=16)
    m.box((0.13, 0.006, 0.18), (0, -0.046, -0.1), "OF_rubber", "#141517", r=0.002)
    bolts(m, [(s * 0.1, 0.042, z) for s in (-1, 1) for z in (-0.2, 0.2)], 0.005)


def _dog_leg(m, side: float) -> None:
    """Origine : axe de hanche. Cuisse vers l'arrière, tibia vers l'avant."""
    joint(m, 0.05, 0.05, (side * 0.02, 0, 0), "x")
    with m.push((side * 0.028, 0, 0), (28, 0, 0)):
        smooth_hull(m, [(0.045, 0.03, 0.05), (0.0, 0.05, 0.1), (-0.09, 0.046, 0.082), (-0.19, 0.034, 0.05), (-0.225, 0.026, 0.036)], 4, axis="y", square=3.2)
        m.box((0.004, 0.1, 0.02), (side * 0.0245, -0.09, 0), "OF_satin", DARK, r=0.0015)
        joint(m, 0.03, 0.048, (0, -0.225, 0), "x", GOLD)
        with m.push((0, -0.225, 0), (-62, 0, 0)):
            smooth_hull(m, [(0.02, 0.022, 0.03), (-0.03, 0.028, 0.044), (-0.14, 0.022, 0.028), (-0.23, 0.018, 0.022)], 4, axis="y", mat="OF_satin", color=GRAPHITE, square=2.8)
            piston(m, (0, -0.02, -0.024), (0, -0.16, -0.018), 0.0065)
            m.ball((0.042, 0.046, 0.05), (0, -0.245, 0.0), "OF_rubber", "#111214", seg=16)


@part
def dog_leg_l(m):
    _dog_leg(m, -1.0)


@part
def dog_leg_r(m):
    _dog_leg(m, 1.0)


@part
def dog_head(m):
    """Origine : axe du cou. Museau vers +z."""
    m.tube([(0, 0, 0), (0, 0.06, 0.03), (0, 0.1, 0.06)], 0.022, "OF_rubber", "#17181b", seg=14, smooth=4)
    for k in range(5):
        m.torus(0.0225, 0.0035, (0, 0.022 + 0.017 * k, 0.012 + 0.009 * k), "OF_satin", "#2f3238", rot=(28, 0, 0), seg=18)
    with m.push((0, 0.135, 0.09)):
        smooth_hull(m, [(-0.09, 0.09, 0.075, 0, 0), (-0.05, 0.15, 0.125, 0, 0.004), (0.02, 0.155, 0.13, 0, 0.004), (0.07, 0.125, 0.1, 0, -0.006), (0.13, 0.085, 0.066, 0, -0.02), (0.165, 0.06, 0.045, 0, -0.024)], 4, axis="z", square=3.0)
        smooth_hull(m, [(0.035, 0.1, 0.03, 0, 0.052), (0.075, 0.118, 0.06, 0, 0.02), (0.098, 0.1, 0.045, 0, 0.012)], 3, axis="z", mat="OF_glass_dark", color="#121418", square=3.0)
        for s in (-1, 1):
            m.cyl(0.0135, 0.004, (s * 0.03, 0.027, 0.0995), "OF_glow", EYES, rot=(76, 0, 0), seg=18, bevel=0.001)
            with m.push((s * 0.05, 0.062, -0.025), (-12, 0, -s * 16)):
                m.loft([[(-0.022, 0, -0.012), (0.022, 0, -0.012), (0.016, 0, 0.012), (-0.016, 0, 0.012)], [(-0.012, 0.055, -0.01), (0.012, 0.055, -0.01), (0.008, 0.055, 0.004), (-0.008, 0.055, 0.004)], [(-0.002, 0.085, -0.012), (0.002, 0.085, -0.012), (0.002, 0.085, -0.006), (-0.002, 0.085, -0.006)]], (0, 0, 0), "OF_satin", DARK)
            joint(m, 0.018, 0.012, (s * 0.078, 0.0, -0.01), "x")
        m.ball((0.03, 0.022, 0.018), (0, -0.012, 0.168), "OF_rubber", "#0d0e10", seg=16)
        m.box((0.052, 0.004, 0.05), (0, -0.046, 0.12), "OF_satin", DARK, r=0.001)


@part
def dog_shell(m):
    """Capot du dos."""
    smooth_hull(m, [(-0.285, 0.11, 0.05, 0, -0.01), (-0.25, 0.195, 0.1, 0, 0.0), (-0.12, 0.225, 0.13, 0, 0.012), (0.08, 0.232, 0.135, 0, 0.014), (0.21, 0.205, 0.108, 0, 0.004), (0.25, 0.14, 0.06, 0, -0.004)], 4, axis="z", square=3.4)
    m.box((0.1, 0.006, 0.26), (0, 0.08, -0.02), "OF_rubber", "#1b1c1f", r=0.002)
    for k in range(7):
        m.box((0.1, 0.004, 0.012), (0, 0.084, -0.13 + 0.036 * k), "OF_rubber", "#2a2c30", r=0.001)
    m.text("CHIEN-CHIEN", 0.03, (0.1165, 0.012, -0.02), "OF_satin", "#f2f2f2", rot=(0, 90, 0), depth=0.0006)
    m.text("CHIEN-CHIEN", 0.03, (-0.1165, 0.012, -0.02), "OF_satin", "#f2f2f2", rot=(0, -90, 0), depth=0.0006)


# --- Bras Cassé --------------------------------------------------------------------------

@part
def arm_base(m):
    m.box((0.62, 0.02, 0.62), (0, 0.01, 0), "OF_metal", "#5a5f66", r=0.004)
    for x in (-0.27, 0.27):
        for z in (-0.27, 0.27):
            m.cyl(0.022, 0.016, (x, 0.028, z), "OF_metal", STEEL, seg=6, bevel=0.002)
    m.lathe([(0.0, 0.02), (0.25, 0.02), (0.25, 0.05), (0.215, 0.09), (0.2, 0.15), (0.2, 0.2), (0.0, 0.2)], (0, 0, 0), "OF_satin", GRAPHITE, seg=48)
    m.cyl(0.206, 0.02, (0, 0.19, 0), "OF_metal", STEEL, seg=48)
    m.box((0.17, 0.11, 0.1), (0, 0.095, -0.24), "OF_satin", DARK, r=0.006)
    for k in range(3):
        m.cyl(0.014, 0.03, (-0.05 + 0.05 * k, 0.1, -0.3), "OF_metal", ALU, axis="z", seg=18)
    for k in range(9):
        a = math.radians(20 + 40 * k)
        m.box((0.05, 0.02, 0.003), (0.2515 * math.sin(a), 0.036, 0.2515 * math.cos(a)), "OF_satin", "#e0a52a" if k % 2 else "#17181a", rot=(0, math.degrees(a), 0), r=0.0)


@part
def arm_turret(m):
    """Tourelle : y = 0 sur la couronne, épaule à y = 0,2."""
    smooth_hull(m, [(0.0, 0.36, 0.36), (0.05, 0.37, 0.36), (0.12, 0.3, 0.32), (0.16, 0.26, 0.28)], 4, axis="y", square=3.4)
    for s in (-1, 1):
        m.extrude([(-0.1, 0.0), (0.1, 0.0), (0.085, 0.2), (0.045, 0.275), (-0.045, 0.275), (-0.085, 0.2)], 0.045, (s * 0.125, 0.03, 0), PAINT, WHITE, r=0.008, rot=(0, 90, 0))
        joint(m, 0.07, 0.05, (s * 0.145, 0.2, 0), "x")
    m.box((0.12, 0.13, 0.13), (0, 0.11, -0.17), "OF_satin", GRAPHITE, r=0.01)
    m.vents(0.09, 0.08, (0, 0.11, -0.236), 7, rot=(0, 180, 0))


@part
def arm_lower(m):
    """Bras : épaule à l'origine, coude à y = 0,62."""
    joint(m, 0.075, 0.19, (0, 0, 0), "x")
    smooth_hull(m, [(-0.04, 0.12, 0.13), (0.06, 0.15, 0.16), (0.2, 0.125, 0.135), (0.42, 0.105, 0.115), (0.56, 0.13, 0.13), (0.66, 0.1, 0.1)], 4, axis="y", square=3.6)
    joint(m, 0.062, 0.175, (0, 0.62, 0), "x")
    m.tube([(0.082, 0.03, -0.05), (0.1, 0.2, -0.09), (0.094, 0.42, -0.09), (0.09, 0.6, -0.05)], 0.013, "OF_rubber", "#17181b", seg=12, smooth=5)
    for y in (0.16, 0.44):
        m.box((0.03, 0.03, 0.05), (0.075, y, -0.075), "OF_metal", ALU, r=0.004)
    m.text("BRAS CASSÉ", 0.05, (-0.0605, 0.31, 0), "OF_satin", "#1b1d21", rot=(0, -90, 90), depth=0.0006)


@part
def arm_upper(m):
    """Avant-bras : coude à l'origine, poignet à (0, 0,16, 0,56)."""
    with m.push((0, 0, 0), (-16, 0, 0)):
        joint(m, 0.06, 0.17, (0, 0, 0), "x")
        smooth_hull(m, [(-0.13, 0.09, 0.09, 0, 0.03), (-0.08, 0.14, 0.13, 0, 0.03), (0.06, 0.135, 0.13, 0, 0.02), (0.2, 0.1, 0.1), (0.42, 0.08, 0.08), (0.5, 0.085, 0.085)], 4, axis="z", square=3.2)
        m.cyl(0.043, 0.05, (0, 0, 0.52), "OF_metal", ALU, axis="z", seg=28)
        joint(m, 0.038, 0.1, (0, 0, 0.57), "x")
        m.cyl(0.05, 0.05, (0, 0.03, -0.14), "OF_satin", GRAPHITE, axis="z", seg=24)
        m.tube([(0.03, 0.09, -0.11), (0.05, 0.12, 0.1), (0.04, 0.07, 0.34), (0.03, 0.05, 0.48)], 0.01, "OF_rubber", "#17181b", seg=10, smooth=5)


@part
def arm_gripper(m):
    """Pince : bride à l'origine, doigts vers +z."""
    m.cyl(0.042, 0.024, (0, 0, 0.012), "OF_metal", STEEL, axis="z", seg=28)
    m.box((0.12, 0.06, 0.05), (0, 0, 0.05), "OF_satin", GRAPHITE, r=0.008)
    m.box((0.16, 0.024, 0.016), (0, 0, 0.082), "OF_metal", ALU, r=0.002)
    for s in (-1, 1):
        m.extrude([(s * x, y) for x, y in ((0, 0), (0.026, 0), (0.03, 0.05), (0.014, 0.12), (0.002, 0.12), (0.006, 0.05))], 0.028, (s * 0.034, 0, 0.088), "OF_satin", "#e0a52a", r=0.003, rot=(90, 0, 0))
        m.box((0.006, 0.026, 0.05), (s * 0.034, 0, 0.18), "OF_rubber", "#111214", r=0.002)
    m.cyl(0.016, 0.02, (0, 0.042, 0.055), "OF_satin", DARK, axis="z", seg=20)
    m.cyl(0.011, 0.003, (0, 0.042, 0.066), "OF_glow", EYES, axis="z", seg=16, bevel=0.0)


# --- Humanoïde et mécha --------------------------------------------------------------------

def _torso(m, heavy: bool) -> None:
    """Origine : taille. Épaules à y = 0,38, cou à y = 0,47. Poitrine ouverte vers +z."""
    k = 1.25 if heavy else 1.0
    m.cyl(0.075, 0.05, (0, 0.012, 0), "OF_metal", ALU, seg=28)
    for j in range(4):
        m.cyl(0.082 + 0.006 * j, 0.022, (0, 0.045 + 0.027 * j, 0), "OF_rubber", "#17181b", seg=28, bevel=0.008)
    m.box((0.3 * k, 0.26, 0.022), (0, 0.29, -0.085), "OF_satin", GRAPHITE, r=0.008)
    smooth_hull(m, [(0.14, 0.2 * k, 0.1, 0, -0.075), (0.22, 0.31 * k, 0.13, 0, -0.08), (0.36, 0.37 * k, 0.14, 0, -0.08), (0.43, 0.3 * k, 0.11, 0, -0.07), (0.455, 0.15 * k, 0.08, 0, -0.05)], 4, axis="y", square=3.4)
    for s in (-1, 1):
        m.box((0.02, 0.24, 0.12), (s * 0.135 * k, 0.28, -0.03), "OF_metal", "#5a5f66", r=0.004)
        joint(m, 0.052 * (1.15 if heavy else 1.0), 0.06, (s * 0.175 * k, 0.38, -0.01), "x")
    m.box((0.27 * k, 0.02, 0.13), (0, 0.155, -0.02), "OF_metal", "#5a5f66", r=0.004)
    m.box((0.27 * k, 0.02, 0.12), (0, 0.42, -0.03), "OF_metal", "#5a5f66", r=0.004)
    m.box((0.15, 0.006, 0.09), (0, 0.168, 0.0), "OF_rubber", "#141517", r=0.002)
    m.cyl(0.036, 0.07, (0, 0.46, -0.02), "OF_rubber", "#17181b", seg=22)
    m.vents(0.15, 0.1, (0, 0.32, -0.1515), 8, rot=(0, 180, 0))
    bolts(m, [(s * 0.135 * k, y, 0.031) for s in (-1, 1) for y in (0.18, 0.4)], 0.006, "z")
    if heavy:
        for s in (-1, 1):
            m.lathe([(0.0, 0.0), (0.034, 0.0), (0.04, 0.03), (0.036, 0.2), (0.026, 0.24), (0.026, 0.2), (0.0, 0.2)], (s * 0.075, 0.2, -0.185), "OF_metal", "#6d7278", seg=24)
            m.box((0.07, 0.03, 0.05), (s * 0.075, 0.3, -0.16), "OF_satin", DARK, r=0.004)


@part
def human_torso(m):
    _torso(m, False)


@part
def mecha_torso(m):
    _torso(m, True)


def _chest(m, heavy: bool) -> None:
    """Plastron : même repère que le torse, posé devant."""
    k = 1.25 if heavy else 1.0
    smooth_hull(m, [(0.15, 0.17 * k, 0.05, 0, 0.045), (0.21, 0.285 * k, 0.09, 0, 0.05), (0.32, 0.335 * k, 0.12, 0, 0.06), (0.4, 0.31 * k, 0.1, 0, 0.045), (0.44, 0.19 * k, 0.05, 0, 0.02)], 5, axis="y", square=3.2)
    m.cyl(0.032, 0.01, (0, 0.325, 0.12), "OF_satin", DARK, axis="z", seg=28)
    m.torus(0.026, 0.0035, (0, 0.325, 0.126), "OF_glow", EYES, axis="z", seg=28)
    m.ball((0.03, 0.03, 0.012), (0, 0.325, 0.125), "OF_glow", EYES, seg=16)
    for s in (-1, 1):
        m.box((0.075 * k, 0.005, 0.004), (s * 0.085 * k, 0.26, 0.104), "OF_satin", DARK, rot=(-8, s * 16, s * 14), r=0.001)
        m.box((0.05 * k, 0.005, 0.004), (s * 0.08 * k, 0.243, 0.1), "OF_satin", DARK, rot=(-10, s * 16, s * 14), r=0.001)
    if heavy:
        for s in (-1, 1):
            m.box((0.1, 0.05, 0.02), (s * 0.1, 0.375, 0.095), "OF_satin", "#17181a", rot=(-14, s * 14, 0), r=0.004)
            for j in range(3):
                m.cyl(0.012, 0.012, (s * (0.072 + 0.028 * j), 0.376, 0.106 - 0.006 * j), "OF_metal", "#c9402f", rot=(76, s * 14, 0), seg=14)
        m.text("DÉMO", 0.05, (0, 0.2, 0.0985), "OF_satin", "#17181a", rot=(-20, 0, 0), depth=0.001)
    else:
        m.text("J-C", 0.026, (0.1, 0.345, 0.108), "OF_satin", "#f2f2f2", rot=(0, 22, 0), depth=0.0006)


@part
def human_chest(m):
    _chest(m, False)


@part
def mecha_chest(m):
    _chest(m, True)


@part
def human_head(m):
    """Origine : haut du cou. Visage vers +z."""
    m.cyl(0.03, 0.05, (0, 0.012, 0), "OF_metal", ALU, seg=20)
    smooth_hull(m, [(0.03, 0.075, 0.09, 0, 0.012), (0.06, 0.13, 0.155, 0, 0.01), (0.13, 0.168, 0.2, 0, 0.0), (0.2, 0.17, 0.205, 0, -0.004), (0.25, 0.135, 0.165, 0, -0.008), (0.274, 0.06, 0.08, 0, -0.012)], 5, axis="y", square=2.5)
    smooth_hull(m, [(0.075, 0.1, 0.05, 0, 0.066), (0.12, 0.14, 0.066, 0, 0.074), (0.17, 0.148, 0.068, 0, 0.074), (0.215, 0.12, 0.05, 0, 0.064)], 5, axis="y", mat="OF_glass_dark", color="#0e1013", square=2.8)
    for s in (-1, 1):
        m.ball((0.026, 0.034, 0.006), (s * 0.032, 0.165, 0.1065), "OF_glow", EYES, seg=16, rot=(0, s * 8, 0))
        joint(m, 0.03, 0.016, (s * 0.088, 0.145, -0.004), "x")
    m.tube([(-0.027, 0.112, 0.104), (-0.012, 0.102, 0.1085), (0.012, 0.102, 0.1085), (0.027, 0.112, 0.104)], 0.0026, "OF_glow", EYES, seg=6, smooth=4)
    m.tube([(0.088, 0.17, -0.01), (0.092, 0.26, -0.02), (0.092, 0.3, -0.022)], 0.003, "OF_metal", STEEL, seg=8)
    m.ball(0.006, (0.092, 0.302, -0.022), "OF_glow", "#ff6a3a", seg=10)


@part
def mecha_head(m):
    m.cyl(0.034, 0.05, (0, 0.012, 0), "OF_metal", ALU, seg=20)
    smooth_hull(m, [(0.03, 0.1, 0.11, 0, 0.0), (0.06, 0.16, 0.17), (0.12, 0.175, 0.19), (0.165, 0.15, 0.16, 0, -0.006), (0.185, 0.08, 0.1, 0, -0.01)], 4, axis="y", square=4.2)
    m.box((0.14, 0.032, 0.03), (0, 0.112, 0.088), "OF_satin", "#0e1013", r=0.006)
    m.box((0.12, 0.012, 0.006), (0, 0.112, 0.103), "OF_glow", "#ff4a3a", r=0.002)
    m.extrude([(-0.05, 0.04), (0.05, 0.04), (0.035, 0.085), (-0.035, 0.085)], 0.03, (0, 0, 0.088), "OF_satin", GRAPHITE, r=0.004)
    for s in (-1, 1):
        m.extrude([(0, 0), (0.02, 0), (0.05, 0.11), (0.04, 0.115), (0.0, 0.03)], 0.012, (s * 0.012, 0.15, 0.075), "OF_metal", GOLD, r=0.002, rot=(-14, 0, 0) if s > 0 else (14, 180, 0))
        joint(m, 0.032, 0.022, (s * 0.092, 0.1, 0), "x")


def _arm(m, side: float, heavy: bool) -> None:
    """Origine : axe d'épaule. Main vers le bas."""
    k = 1.35 if heavy else 1.0
    x = side * 0.035
    joint(m, 0.05 * k, 0.05, (side * 0.012, 0, 0), "x")
    smooth_hull(m, [(0.062 * k, 0.05 * k, 0.06 * k, x), (0.035, 0.1 * k, 0.12 * k, x), (-0.02, 0.104 * k, 0.122 * k, x), (-0.075, 0.075 * k, 0.09 * k, x)], 4, axis="y", square=2.7)
    m.tube([(x, -0.06, 0), (x, -0.25, 0)], 0.026 * k, "OF_satin", GRAPHITE, seg=18)
    piston(m, (x, -0.08, 0.034 * k), (x, -0.235, 0.036 * k), 0.008 * k)
    joint(m, 0.034 * k, 0.07 * k, (x, -0.27, 0), "x", GOLD)
    smooth_hull(m, [(-0.285, 0.058 * k, 0.062 * k, x, 0.002), (-0.34, 0.082 * k, 0.09 * k, x, 0.004), (-0.44, 0.068 * k, 0.074 * k, x, 0.006), (-0.51, 0.05 * k, 0.054 * k, x, 0.008)], 4, axis="y", square=2.9)
    m.box((0.004, 0.09, 0.012), (x + side * 0.0405 * k, -0.4, 0.004), "OF_glow", EYES, r=0.001)
    if heavy and side > 0:
        m.cyl(0.05, 0.14, (x, -0.58, 0.008), "OF_metal", "#5a5f66", seg=28)
        for j in range(6):
            a = math.pi / 3 * j
            m.cyl(0.012, 0.17, (x + 0.03 * math.cos(a), -0.6, 0.008 + 0.03 * math.sin(a)), "OF_metal", STEEL, seg=14)
        m.torus(0.05, 0.006, (x, -0.655, 0.008), "OF_metal", "#e0a52a", seg=28)
        m.text("CONFETTIS", 0.02, (x, -0.56, 0.0595), "OF_satin", "#ffd23a", depth=0.0004)
    else:
        with m.push((x, -0.515, 0.008)):
            hand(m, side, k)


@part
def human_arm_l(m):
    _arm(m, -1.0, False)


@part
def human_arm_r(m):
    _arm(m, 1.0, False)


@part
def mecha_arm_l(m):
    _arm(m, -1.0, True)


@part
def mecha_arm_r(m):
    _arm(m, 1.0, True)


def _pelvis(m, heavy: bool) -> None:
    """Origine : taille ; hanches à y = −0,1."""
    k = 1.25 if heavy else 1.0
    smooth_hull(m, [(-0.17, 0.09 * k, 0.09), (-0.13, 0.19 * k, 0.15), (-0.07, 0.25 * k, 0.17), (-0.02, 0.22 * k, 0.15), (0.0, 0.15 * k, 0.12)], 4, axis="y", square=3.2)
    m.cyl(0.078, 0.02, (0, 0.0, 0), "OF_metal", ALU, seg=28)
    for s in (-1, 1):
        joint(m, 0.05 * k, 0.05, (s * 0.115 * k, -0.1, 0), "x")
    m.box((0.06, 0.05, 0.012), (0, -0.08, 0.083), "OF_satin", DARK, r=0.004)
    m.box((0.03, 0.006, 0.004), (0, -0.075, 0.09), "OF_glow", EYES, r=0.001)
    if heavy:
        for s in (-1, 1):
            m.box((0.11, 0.13, 0.02), (s * 0.08, -0.13, 0.1), "OF_satin", GRAPHITE, rot=(-8, 0, 0), r=0.006)


@part
def human_pelvis(m):
    _pelvis(m, False)


@part
def mecha_pelvis(m):
    _pelvis(m, True)


def _leg(m, side: float, heavy: bool) -> None:
    """Origine : hanche. Semelle à y = −0,84."""
    k = 1.4 if heavy else 1.0
    joint(m, 0.05 * k, 0.05, (0, 0, 0), "x")
    smooth_hull(m, [(0.045, 0.07 * k, 0.08 * k), (-0.02, 0.115 * k, 0.14 * k), (-0.14, 0.112 * k, 0.135 * k, 0, 0.004), (-0.28, 0.084 * k, 0.095 * k, 0, 0.004), (-0.345, 0.066 * k, 0.072 * k)], 4, axis="y", square=2.8)
    m.box((0.004, 0.16, 0.03), (side * 0.0565 * k, -0.13, 0), "OF_satin", DARK, r=0.0015)
    joint(m, 0.043 * k, 0.09 * k, (0, -0.39, 0), "x", GOLD)
    m.ball((0.066 * k, 0.076 * k, 0.03), (0, -0.39, 0.038 * k), PAINT, TRIM, seg=20)
    smooth_hull(m, [(-0.43, 0.066 * k, 0.076 * k, 0, 0), (-0.5, 0.092 * k, 0.112 * k, 0, -0.008), (-0.63, 0.074 * k, 0.086 * k, 0, -0.004), (-0.745, 0.052 * k, 0.06 * k)], 4, axis="y", square=2.8)
    piston(m, (0, -0.45, -0.052 * k), (0, -0.7, -0.034 * k), 0.009 * k)
    joint(m, 0.028 * k, 0.07 * k, (0, -0.765, 0), "x")
    smooth_hull(m, [(-0.095, 0.06 * k, 0.045, 0, -0.812), (-0.07, 0.085 * k, 0.07, 0, -0.8), (0.0, 0.088 * k, 0.082, 0, -0.794), (0.09, 0.092 * k, 0.052, 0, -0.808), (0.145, 0.074 * k, 0.034, 0, -0.816)], 4, axis="z", mat="OF_satin", color=GRAPHITE, square=3.4)
    m.box((0.092 * k, 0.014, 0.235), (0, -0.833, 0.025), "OF_rubber", "#111214", r=0.005)
    for j in range(7):
        m.box((0.093 * k, 0.005, 0.008), (0, -0.8385, -0.07 + 0.032 * j), "OF_rubber", "#1f2023", r=0.001, seg=1)
    if heavy:
        m.box((0.12, 0.17, 0.03), (0, -0.56, 0.075), "OF_satin", GRAPHITE, rot=(4, 0, 0), r=0.008)
        m.box((0.05, 0.1, 0.006), (0, -0.56, 0.092), "OF_satin", "#e0a52a", rot=(4, 0, 0), r=0.002)


@part
def human_leg_l(m):
    _leg(m, -1.0, False)


@part
def human_leg_r(m):
    _leg(m, 1.0, False)


@part
def mecha_leg_l(m):
    _leg(m, -1.0, True)


@part
def mecha_leg_r(m):
    _leg(m, 1.0, True)


@part
def mecha_pod(m):
    """Épaulière lance-confettis (origine : dessus de l'épaule)."""
    m.box((0.16, 0.13, 0.2), (0, 0.075, 0), PAINT, WHITE, r=0.016, seg=3)
    m.box((0.13, 0.1, 0.012), (0, 0.078, 0.102), "OF_satin", "#141517", r=0.004)
    for i in range(3):
        for j in range(2):
            x, y = -0.04 + 0.04 * i, 0.056 + 0.042 * j
            m.cyl(0.0155, 0.02, (x, y, 0.106), "OF_metal", "#5a5f66", axis="z", seg=18)
            m.ball((0.024, 0.024, 0.026), (x, y, 0.112), "OF_satin", ("#ff4a7a", "#ffd23a", "#3ddc84", "#4aa8ff", "#b06aff", "#ff8a1f")[i + 3 * j], seg=12)
    m.cyl(0.03, 0.03, (0, 0.0, 0), "OF_metal", ALU, seg=20)
