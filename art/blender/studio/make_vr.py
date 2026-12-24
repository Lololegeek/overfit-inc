"""Habitacle de la voiture de la boîte, vu de l'intérieur (version casque) : il
remplace la carrosserie quand on est au volant. Même repère que `car_body` :
avant vers +z, conducteur à gauche (+x)."""

from __future__ import annotations

import math

from kit import shade
from registry import model

DARK = "#1d1e22"
GREY = "#2c2e34"
PLUSH = "#3a3b44"


def _seat(m, x: float, z: float, width: float = 0.5) -> None:
    m.cushion((width, 0.17, 0.5), (x, 0.4, z), "OF_fabric", PLUSH)
    m.cushion((width - 0.04, 0.62, 0.15), (x, 0.74, z - 0.3), "OF_fabric", PLUSH, rot=(-12, 0, 0))
    m.cushion((width * 0.55, 0.16, 0.1), (x, 1.13, z - 0.38), "OF_fabric", PLUSH, rot=(-8, 0, 0))
    for side in (-1, 1):
        m.cushion((0.1, 0.46, 0.19), (x + side * (width * 0.5 - 0.05), 0.68, z - 0.24), "OF_fabric", "#5a3fd0", rot=(-12, 0, 0))
        m.cyl(0.006, 0.12, (x + side * 0.06, 1.03, z - 0.37), "OF_chrome", "#b9bec4", seg=8)
    m.box((width - 0.08, 0.14, 0.42), (x, 0.27, z), "OF_matte", DARK, r=0.02)


@model("vr")
def cockpit(m) -> None:
    """Planche de bord, portières, montants, sièges, pavillon et capot."""
    # Capot et ailes : ce qu'on voit de la voiture devant soi.
    def hood(u, v):
        return 0.945 - 0.32 * max(0.0, v - 0.05) ** 2.2 - 0.05 * abs(u) ** 3 + (0.012 if abs(abs(u) - 0.36) < 0.05 else 0.0)
    steps = 10
    rows = []
    for k in range(steps + 1):
        v = k / steps
        z = 0.93 + 0.9 * v
        wide = 0.8 - 0.16 * v ** 2.6
        line = [(-1 + 2 * i / 12) for i in range(13)]
        top = [(u * wide, hood(u, v), z) for u in line]
        rows.append(top + [(x, y - 0.03, z) for x, y, _z in reversed(top)])
    m.loft(rows, mat="Paint_gloss", color="#f2f2f2", sharp=40)
    # Planche de bord : un boudin tendu d'une portière à l'autre.
    m.side([(0.98, 0.93), (0.6, 0.935), (0.44, 0.915), (0.345, 0.865), (0.335, 0.8), (0.4, 0.74), (0.43, 0.62), (0.5, 0.52), (0.98, 0.5)], 1.52, (0, 0, 0), mat="OF_matte", color=DARK, r=0.02)
    m.side([(0.5, 0.928), (0.4, 0.905), (0.36, 0.87), (0.352, 0.85), (0.5, 0.85)], 1.5, (0, 0.002, -0.002), mat="OF_satin", color="#4c35b5", r=0.004)
    # Compteurs, sous une casquette.
    m.box((0.36, 0.13, 0.03), (0.36, 0.915, 0.36), "OF_gloss", "#08090c", r=0.012, rot=(20, 0, 0))
    m.box((0.4, 0.022, 0.15), (0.36, 0.992, 0.4), "OF_matte", DARK, r=0.01, rot=(8, 0, 0))
    for side in (-1, 1):
        m.box((0.02, 0.13, 0.12), (0.36 + side * 0.19, 0.93, 0.4), "OF_matte", DARK, r=0.008)
    # Écran central et commandes.
    m.box((0.27, 0.165, 0.022), (-0.03, 0.905, 0.335), "OF_gloss", "#0a0b10", r=0.01, rot=(14, 0, 0))
    m.tile(0.24, 0.135, (-0.03, 0.9068, 0.3228), "OF_glow", "#2a1d66", rot=(-14, 180, 0))
    m.text("OVERFIT DRIVE", 0.022, (-0.03, 0.935, 0.3285), "OF_glow", "#7df3ff", rot=(-14, 180, 0), depth=0.0003)
    m.text("itinéraire : tout droit", 0.0145, (-0.03, 0.905, 0.321), "OF_glow", "#e8e4ff", rot=(-14, 180, 0), depth=0.0003)
    m.text("précision : 100 % (sur les routes connues)", 0.0095, (-0.03, 0.878, 0.3143), "OF_glow", "#b7a9ff", rot=(-14, 180, 0), depth=0.0003)
    for x in (0.64, 0.12, -0.24, -0.66):
        m.box((0.12, 0.07, 0.03), (x, 0.815, 0.35), "OF_gloss", "#0b0c0f", r=0.01, rot=(-8, 0, 0))
        for k in range(4):
            m.box((0.105, 0.004, 0.02), (x, 0.79 + 0.016 * k, 0.337), "OF_satin", "#50535c", r=0.001, rot=(-20, 0, 0))
    m.box((0.42, 0.17, 0.02), (-0.44, 0.68, 0.41), "OF_matte", GREY, r=0.015, rot=(-14, 0, 0))
    m.box((0.1, 0.018, 0.016), (-0.44, 0.745, 0.386), "OF_chrome", "#aab0b8", r=0.005)
    # Console et tunnel.
    m.box((0.2, 0.3, 0.95), (-0.02, 0.36, 0.0), "OF_matte", DARK, r=0.03)
    m.box((0.15, 0.012, 0.3), (-0.02, 0.513, 0.05), "OF_gloss", "#101116", r=0.005)
    m.cushion((0.17, 0.09, 0.3), (-0.02, 0.54, -0.3), "OF_leather", "#26272d")
    for z in (0.24, 0.33):
        m.cyl(0.036, 0.03, (-0.02, 0.51, z), "OF_rubber", "#08080a", seg=20)
    m.lathe([(0, 0), (0.026, 0), (0.033, 0.1), (0.034, 0.104), (0.0, 0.104)], (-0.02, 0.5, 0.33), "OF_satin", "#f4f1ea", seg=20)
    m.cyl(0.035, 0.008, (-0.02, 0.607, 0.33), "OF_satin", "#5a3fd0", seg=20)
    # Portières, accoudoirs, vitres baissées.
    for side in (-1, 1):
        m.box((0.07, 0.56, 1.75), (side * 0.8, 0.62, 0.02), "OF_matte", GREY, r=0.03)
        m.box((0.075, 0.03, 1.8), (side * 0.8, 0.915, 0.02), "OF_rubber", "#101114", r=0.01)
        m.box((0.035, 0.05, 1.86), (side * 0.845, 0.9, 0.02), "Paint_gloss", "#f2f2f2", r=0.012)
        m.cushion((0.09, 0.07, 0.46), (side * 0.745, 0.68, -0.12), "OF_leather", "#26272d")
        m.box((0.012, 0.16, 0.5), (side * 0.763, 0.8, 0.0), "OF_fabric", "#5a3fd0", r=0.005)
        m.tube([(side * 0.752, 0.79, 0.2), (side * 0.73, 0.79, 0.24), (side * 0.752, 0.79, 0.33)], 0.008, "OF_chrome", "#b9bec4", seg=8, smooth=4)
        m.cyl(0.075, 0.012, (side * 0.762, 0.47, 0.34), "OF_matte", "#0c0c0e", axis="x", seg=24)
        # Montants avant et arrière, rétroviseur.
        m.tube([(side * 0.77, 0.92, 0.93), (side * 0.72, 1.08, 0.7), (side * 0.65, 1.23, 0.42), (side * 0.6, 1.3, 0.24)], 0.034, "OF_matte", "#26272c", seg=10, smooth=4)
        m.tube([(side * 0.8, 0.9, -0.42), (side * 0.71, 1.12, -0.45), (side * 0.61, 1.3, -0.48)], 0.036, "OF_matte", "#26272c", seg=10, smooth=4)
        m.tube([(side * 0.78, 0.9, -1.45), (side * 0.7, 1.12, -1.32), (side * 0.6, 1.29, -1.15)], 0.05, "OF_matte", "#26272c", seg=10, smooth=4)
        m.tube([(side * 0.6, 1.3, 0.24), (side * 0.615, 1.312, -0.4), (side * 0.6, 1.29, -1.15)], 0.03, "OF_matte", "#26272c", seg=10, smooth=4)
        m.tube([(side * 0.565, 1.262, -0.2), (side * 0.55, 1.235, -0.17), (side * 0.55, 1.235, -0.03), (side * 0.565, 1.262, 0.0)], 0.009, "OF_satin", "#8b8d95", seg=8, smooth=3)
        m.box((0.17, 0.11, 0.08), (side * 0.965, 0.985, 0.66), "Paint_gloss", "#f2f2f2", r=0.035)
        m.box((0.145, 0.088, 0.004), (side * 0.965, 0.985, 0.6185), "OF_chrome", "#c9d3dc", r=0.001)
        m.box((0.07, 0.025, 0.04), (side * 0.87, 0.94, 0.66), "OF_matte", "#101114", r=0.008)
    # Pavillon, pare-soleil, rétroviseur intérieur.
    m.box((1.2, 0.026, 1.42), (0, 1.318, -0.46), "OF_fabric", "#c9c6bd", r=0.01)
    m.box((1.26, 0.022, 1.46), (0, 1.342, -0.46), "Paint_gloss", "#f2f2f2", r=0.01)
    m.box((1.2, 0.03, 0.05), (0, 1.302, 0.245), "OF_matte", "#26272c", r=0.01)
    for x in (-0.33, 0.33):
        m.box((0.42, 0.014, 0.15), (x, 1.292, 0.15), "OF_fabric", "#bdb9ae", r=0.006, rot=(-6, 0, 0))
    m.box((0.22, 0.065, 0.02), (0, 1.235, 0.26), "OF_matte", "#141519", r=0.02)
    m.box((0.2, 0.05, 0.004), (0, 1.235, 0.2485), "OF_chrome", "#aebccc", r=0.001)
    m.cyl(0.006, 0.07, (0, 1.28, 0.265), "OF_matte", "#141519", seg=8)
    # Pampille : un dé au rétroviseur, évidemment truqué.
    m.tube([(0.05, 1.21, 0.255), (0.055, 1.12, 0.255)], 0.0015, "OF_fabric", "#f2f2f2", seg=5)
    m.box((0.038, 0.038, 0.038), (0.055, 1.1, 0.255), "OF_fabric", "#ff5ca8", r=0.006, rot=(12, 24, 8))
    # Plancher, pédales, sièges, banquette.
    m.box((1.68, 0.04, 2.35), (0, 0.2, -0.3), "OF_carpet", "#1a1b1f", r=0.005)
    for x, w in ((0.29, 0.05), (0.4, 0.08), (0.5, 0.05)):
        m.box((w, 0.085, 0.012), (x, 0.36, 0.5), "OF_metal", "#8b9097", r=0.006, rot=(-32, 0, 0))
    _seat(m, 0.36, -0.38)
    _seat(m, -0.38, -0.38)
    m.cushion((1.25, 0.18, 0.5), (0, 0.42, -1.12), "OF_fabric", PLUSH)
    m.cushion((1.25, 0.56, 0.16), (0, 0.72, -1.42), "OF_fabric", PLUSH, rot=(-10, 0, 0))
    m.box((1.5, 0.04, 0.4), (0, 0.93, -1.62), "OF_matte", DARK, r=0.01)
    # Souvenirs de la boîte sur la planche de bord.
    m.ball((0.034, 0.027, 0.04), (-0.4, 0.962, 0.6), "OF_satin", "#ffd23f")
    m.ball((0.021, 0.021, 0.021), (-0.4, 0.998, 0.578), "OF_satin", "#ffd23f")
    m.box((0.016, 0.006, 0.016), (-0.4, 0.995, 0.556), "OF_satin", "#ff8a2a", r=0.002)
    m.box((0.075, 0.002, 0.075), (-0.2, 0.9395, 0.5), "OF_paper", "#ffe66b", r=0.0, rot=(-3, 12, 0))
    m.text("NE PAS FAIRE\nCONFIANCE\nAU GPS", 0.011, (-0.2, 0.9425, 0.5), "OF_matte", "#2a2410", rot=(-93, 192, 0), depth=0.0002)


@model("vr")
def steering_wheel(m) -> None:
    """Volant posé à plat : +y vers le conducteur, haut du volant vers +z."""
    m.torus(0.17, 0.0165, (0, 0, 0), "OF_leather", "#1b1c20", axis="y")
    for a in (62, 118, 242, 298):
        t = math.radians(a)
        m.torus(0.0168, 0.0022, (0.17 * math.sin(t), 0, 0.17 * math.cos(t)), "OF_satin", "#6d4df0", axis="x" if abs(math.cos(t)) > 0.7 else "z")
    for a in (90, 180, 270):
        t = math.radians(a)
        m.box((0.03, 0.012, 0.12), (0.105 * math.sin(t), -0.006, 0.105 * math.cos(t)), "OF_satin", "#3a3c44", r=0.005, rot=(0, a, 0))
    m.lathe([(0.0, 0.014), (0.045, 0.012), (0.06, 0.004), (0.064, -0.012), (0.05, -0.03), (0.0, -0.032)], mat="OF_matte", color="#22242a", seg=28)
    m.torus(0.03, 0.0022, (0, 0.0132, 0), "OF_chrome", "#c9cdd4", axis="y")
    m.text("OVERFIT", 0.0125, (0, 0.0142, 0), "OF_chrome", "#d6dae0", rot=(-90, 180, 0), depth=0.0006)
    m.cyl(0.024, 0.12, (0, -0.085, 0), "OF_matte", "#141518", seg=16)


@model("vr")
def drive_lever(m) -> None:
    """Levier de marche : pousser pour avancer, tirer pour reculer."""
    m.lathe([(0.0, 0.0), (0.052, 0.0), (0.044, 0.02), (0.03, 0.04), (0.018, 0.055), (0.0, 0.056)], (0, -0.05, 0), "OF_leather", "#1f2025", seg=20)
    m.cyl(0.0085, 0.17, (0, 0.07, 0), "OF_chrome", "#c3c7cc", seg=12)
    m.lathe([(0.0, 0.0), (0.014, 0.0), (0.024, 0.02), (0.027, 0.042), (0.02, 0.062), (0.0, 0.068)], (0, 0.14, 0), "OF_satin", "#6d4df0", seg=22)
    m.torus(0.0255, 0.0018, (0, 0.18, 0), "OF_chrome", "#e2e5ea", axis="y")
    m.text("↑", 0.02, (0, 0.2085, 0), "OF_satin", "#ffffff", rot=(-90, 180, 0), depth=0.0005)
