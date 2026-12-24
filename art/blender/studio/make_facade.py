"""Pièces des façades simples : fenêtre, vitrine, porte, store, corniche.

Les vitres gardent les noms de matériaux que le jeu remplace par ses propres
vitres (reflets le jour, lampes la nuit)."""

from __future__ import annotations

import math

from kit import shade
from registry import model

PAINTED = "#d8d4c8"
STONE = "#c6bead"
ALU = "#2b2e32"
STEEL = "#a9aeb4"


@model("street")
def window(m) -> None:
    m.grounded = False
    # Encadrement de pierre, linteau à clé, appui à larmier.
    for x in (-0.64, 0.64):
        m.box((0.09, 1.5, 0.1), (x, 0.75, 0.02), "OF_concrete", STONE, r=0.008)
    m.box((1.44, 0.15, 0.12), (0, 1.575, 0.03), "OF_concrete", STONE, r=0.01)
    m.box((0.15, 0.19, 0.15), (0, 1.58, 0.035), "OF_concrete", shade(STONE, 1.05), r=0.012)
    m.side([(-0.11, 0.0), (0.12, -0.02), (0.15, -0.03), (0.15, -0.065), (0.13, -0.065), (0.12, -0.055), (-0.11, -0.06)], 1.42, mat="OF_concrete", color=STONE, r=0.004)
    # Dormant, deux vantaux à petits bois, crémone.
    for x in (-0.57, 0.57):
        m.box((0.06, 1.5, 0.12), (x, 0.75, -0.1), "OF_satin", PAINTED, r=0.005)
    for y in (0.03, 1.47):
        m.box((1.16, 0.06, 0.12), (0, y, -0.1), "OF_satin", PAINTED, r=0.005)
    for s in (-1, 1):
        for x in (0.035, 0.51):
            m.box((0.055, 1.38, 0.05), (s * x, 0.75, -0.085), "OF_satin", PAINTED, r=0.007)
        for y in (0.09, 1.41):
            m.box((0.5, 0.06, 0.05), (s * 0.272, y, -0.085), "OF_satin", PAINTED, r=0.007)
        for y in (0.53, 0.97):
            m.box((0.44, 0.022, 0.03), (s * 0.272, y, -0.095), "OF_satin", PAINTED, r=0.004, seg=1)
    m.cyl(0.006, 0.9, (0.0, 0.78, -0.055), "OF_metal", "#6d7278", seg=8)
    m.ball((0.03, 0.05, 0.03), (0.0, 0.72, -0.05), "OF_brass", "#b8954f", seg=10)
    m.box((1.06, 1.34, 0.006), (0, 0.75, -0.115), "FacadeWindowGlass", "#ffffff", r=0.0)
    m.grid(0.4, 1.3, lambda u, v: 0.018 * math.sin(u * 14), (-0.33, 0.75, -0.2), "OF_fabric", "#cfc7b6", 14, rot=(90, 0, 0))
    m.grid(0.26, 1.3, lambda u, v: 0.018 * math.sin(u * 10), (0.4, 0.75, -0.2), "OF_fabric", "#cfc7b6", 10, rot=(90, 0, 0))


@model("street")
def storefront(m) -> None:
    m.grounded = False
    for x in (-0.72, 0.72):
        m.box((0.06, 2.6, 0.14), (x, 1.3, -0.08), "OF_metal", ALU, r=0.006)
    for y, h in ((2.57, 0.07), (1.98, 0.05), (0.33, 0.05)):
        m.box((1.4, h, 0.12), (0, y, -0.08), "OF_metal", ALU, r=0.005)
    m.box((1.4, 0.31, 0.09), (0, 0.155, -0.08), "OF_satin", "#33373c", r=0.004)
    m.box((1.24, 0.19, 0.02), (0, 0.165, -0.035), "OF_satin", "#3d4248", r=0.012)
    m.box((1.5, 0.03, 0.16), (0, 0.015, -0.06), "OF_concrete", "#a9a498", r=0.004)
    for x in (-0.685, 0.685):
        m.box((0.012, 2.2, 0.03), (x, 1.44, -0.075), "OF_rubber", "#141517", r=0.0)
    m.box((1.38, 1.6, 0.012), (0, 1.155, -0.1), "OF_glass", "#dfe9ec", r=0.0)
    m.box((1.38, 0.53, 0.012), (0, 2.27, -0.1), "OF_glass", "#dfe9ec", r=0.0)


@model("street")
def door_frame(m) -> None:
    m.grounded = False
    for x in (-0.86, 0.86):
        m.box((0.14, 2.5, 0.2), (x, 1.25, -0.04), "OF_metal", ALU, r=0.01)
        m.box((0.05, 2.3, 0.03), (x, 1.25, 0.07), "OF_metal", shade(ALU, 1.35), r=0.008)
        m.box((0.18, 0.2, 0.24), (x, 0.1, -0.04), "OF_concrete", STONE, r=0.012)
    m.box((1.86, 0.18, 0.2), (0, 2.55, -0.04), "OF_metal", ALU, r=0.01)
    m.box((1.8, 0.03, 0.5), (0, 0.015, 0), "OF_concrete", "#a9a498", r=0.006)
    m.box((1.3, 0.008, 0.34), (0, 0.032, 0.05), "OF_rubber", "#1c1d1f", r=0.0)
    for k in range(16):
        m.box((1.26, 0.006, 0.008), (0, 0.038, -0.09 + 0.0187 * k), "OF_rubber", "#2c2e31", r=0.0)
    # Marquise en verre tenue par deux tirants.
    m.side([(-0.14, 2.7), (0.86, 2.63), (0.87, 2.65), (0.87, 2.69), (-0.14, 2.76)], 2.4, mat="OF_metal", color=ALU, r=0.004)
    for x in (-1.05, 1.05):
        m.tube([(x, 2.7, 0.72), (x, 3.12, -0.12)], 0.01, "OF_metal", STEEL, seg=8)
        m.cyl(0.035, 0.03, (x, 3.12, -0.13), "OF_metal", STEEL, axis="z", seg=14)
    m.box((0.5, 0.012, 0.09), (0, 2.652, 0.35), "OF_glow", "#ffe9c4", r=0.0)


@model("street")
def awning(m) -> None:
    m.grounded = False
    top = [(0.0, 0.04), (0.45, -0.1), (0.9, -0.27), (1.27, -0.44)]
    for k in range(4):
        x = -0.375 + 0.25 * k
        mat, tone = ("Paint_fabric", "#f2f2f2") if k % 2 == 0 else ("OF_fabric", "#ece6d8")
        rows = [[(x - 0.125, y, z), (x + 0.125, y, z), (x + 0.125, y - 0.008, z), (x - 0.125, y - 0.008, z)] for z, y in top]
        m.loft(rows, mat=mat, color=tone, sharp=50)
        flap = [(-0.125, 0.0), (0.125, 0.0), (0.125, -0.15), (0.09, -0.2), (0.0, -0.22), (-0.09, -0.2), (-0.125, -0.15)]
        m.extrude(list(reversed(flap)), 0.006, (x, -0.44, 1.273), mat, tone, r=0.0)
    m.cyl(0.05, 1.0, (0, 0.02, 0.03), "OF_metal", STEEL, axis="x", seg=16, bevel=0)
    m.cyl(0.016, 1.0, (0, -0.452, 1.262), "OF_metal", STEEL, axis="x", seg=10, bevel=0)
    m.tube([(0.47, -0.5, 0.03), (0.47, -0.33, 0.66), (0.47, -0.46, 1.25)], 0.012, "OF_metal", STEEL, seg=8)


@model("street")
def cornice(m) -> None:
    m.grounded = False
    profile = [(0.0, 0.0), (0.05, 0.0), (0.06, 0.03), (0.09, 0.05), (0.09, 0.09), (0.15, 0.12), (0.2, 0.15), (0.21, 0.17), (0.21, 0.205), (0.22, 0.215), (0.22, 0.24), (0.0, 0.25)]
    m.side(profile, 1.0, mat="OF_concrete", color=STONE, r=0.0)
    for k in range(5):
        m.box((0.08, 0.05, 0.06), (-0.4 + 0.2 * k, 0.092, 0.115), "OF_concrete", shade(STONE, 1.04), r=0.004, seg=1)
