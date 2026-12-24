"""Établi de montage du garage et ses outils."""

from __future__ import annotations

import math

from kit import shade
from registry import model

STEEL = "#b9bec4"


@model("workshop")
def workbench(m) -> None:
    """Établi central 1,9 × 0,86 m, plateau à 0,88 m, bandeau d'outils au fond (−z)."""
    for x in (-0.86, 0.86):
        for z in (-0.35, 0.35):
            m.box((0.06, 0.82, 0.06), (x, 0.42, z), "OF_metal", "#2f3a45", r=0.004)
            m.cyl(0.032, 0.02, (x, 0.01, z), "OF_rubber", "#141517", seg=18)
        m.box((0.045, 0.05, 0.66), (x, 0.2, 0), "OF_metal", "#2f3a45", r=0.004)
        m.box((0.045, 0.05, 0.66), (x, 0.77, 0), "OF_metal", "#2f3a45", r=0.004)
    for z in (-0.35, 0.35):
        m.box((1.68, 0.06, 0.04), (0, 0.79, z), "OF_metal", "#2f3a45", r=0.004)
    m.box((1.68, 0.024, 0.66), (0, 0.235, 0), "OF_planks", "#b99a6c", r=0.003)
    for k in range(5):
        m.box((1.9, 0.045, 0.168), (0, 0.8575, -0.344 + 0.172 * k), "OF_oak", shade("#d2b286", m.random.uniform(0.9, 1.05)), r=0.004)
    # Tapis antistatique gradué.
    m.box((1.24, 0.003, 0.74), (0, 0.8812, 0.03), "OF_rubber", "#1f4a52", r=0.001)
    for k in range(13):
        x = -0.6 + 0.1 * k
        m.tile(0.0012, 0.72, (x, 0.8829, 0.03), "OF_matte", "#3d7480", rot=(-90, 0, 0))
    for k in range(8):
        m.tile(1.2, 0.0012, (0, 0.8829, -0.32 + 0.1 * k), "OF_matte", "#3d7480", rot=(-90, 0, 0))
    m.text("ZONE DE MONTAGE · LES VIS EN TROP SONT NORMALES", 0.02, (0, 0.8832, 0.382), "OF_matte", "#9fd3dc", rot=(-90, 0, 0), depth=0.0002)
    # Bandeau arrière : prises, outils, voyant.
    m.box((1.9, 0.16, 0.024), (0, 0.96, -0.424), "OF_metal", "#3a4652", r=0.003)
    m.box((0.42, 0.055, 0.04), (0.6, 0.94, -0.4), "OF_satin", "#e8e6df", r=0.005)
    for k in range(6):
        m.cyl(0.018, 0.004, (0.43 + 0.065 * k, 0.94, -0.379), "OF_satin", "#cfccc2", axis="z", seg=20)
        for s in (-1, 1):
            m.cyl(0.003, 0.002, (0.43 + 0.065 * k + s * 0.0075, 0.94, -0.3765), "OF_matte", "#141517", axis="z", seg=8)
    for k, (tone, length) in enumerate((("#c9402f", 0.17), ("#e0a52a", 0.15), ("#3a6fb0", 0.13), ("#3ddc84", 0.11))):
        x = -0.86 + 0.05 * k
        m.lathe([(0.0, 0.0), (0.011, 0.002), (0.013, 0.03), (0.01, 0.07), (0.008, 0.08), (0.0, 0.08)], (x, 0.97, -0.396), "OF_satin", tone, seg=14)
        m.cyl(0.003, length * 0.6, (x, 0.97 - length * 0.3, -0.396), "OF_chrome", STEEL, seg=10)
    m.extrude([(-0.07, -0.008), (0.05, -0.006), (0.06, -0.018), (0.078, -0.014), (0.07, 0.0), (0.078, 0.014), (0.06, 0.018), (0.05, 0.006), (-0.07, 0.008)], 0.006, (-0.58, 0.965, -0.408), "OF_chrome", STEEL, r=0.0015)
    m.text("ATELIER", 0.05, (-0.12, 0.965, -0.411), "OF_satin", "#ffc247", depth=0.001)
    for s in (-1, 1):
        m.box((0.44, 0.13, 0.5), (s * 0.55, 0.7, 0.08), "OF_satin", "#c0392b", r=0.006)
        m.box((0.42, 0.115, 0.012), (s * 0.55, 0.7, 0.334), "OF_satin", "#cf4636", r=0.004)
        m.tube([(s * 0.55 - 0.08, 0.7, 0.34), (s * 0.55 - 0.08, 0.7, 0.362), (s * 0.55 + 0.08, 0.7, 0.362), (s * 0.55 + 0.08, 0.7, 0.34)], 0.006, "OF_chrome", STEEL, seg=10)
    m.box((0.34, 0.24, 0.3), (-0.55, 0.367, -0.02), "OF_cardboard", "#c79a63", r=0.004)
    m.text("PIÈCES EN TROP", 0.032, (-0.55, 0.38, 0.1315), "OF_matte", "#3a2a18", depth=0.0004)
    m.box((0.3, 0.16, 0.26), (0.0, 0.327, 0.04), "OF_cardboard", "#b98d58", r=0.004, rot=(0, 8, 0))
    m.box((0.36, 0.2, 0.26), (0.58, 0.347, 0.0), "OF_satin", "#2a6fb0", r=0.01)


@model("workshop")
def power_button(m) -> None:
    """Gros bouton de mise sous tension, avec capot de sécurité inutile."""
    m.box((0.12, 0.05, 0.1), (0, 0.025, 0), "OF_satin", "#e0a52a", r=0.008)
    for k in range(4):
        m.box((0.014, 0.0505, 0.002), (-0.045 + 0.03 * k, 0.025, 0.0505), "OF_satin", "#17181a", rot=(0, 0, 24), r=0.0)
    m.cyl(0.036, 0.012, (0, 0.056, 0), "OF_metal", STEEL, seg=32)
    m.lathe([(0.0, 0.0), (0.029, 0.0), (0.03, 0.012), (0.026, 0.02), (0.0, 0.024)], (0, 0.06, 0), "OF_gloss", "#e02a2a", seg=32)


@model("workshop")
def screwdriver(m) -> None:
    """Visseuse : la pointe est à l'origine, le corps vers +y."""
    m.grounded = False
    m.cyl(0.0032, 0.05, (0, 0.025, 0), "OF_chrome", STEEL, seg=10, bevel=0.001)
    m.lathe([(0.0, 0.048), (0.009, 0.048), (0.011, 0.062), (0.016, 0.07), (0.018, 0.078), (0.018, 0.09), (0.0, 0.09)], (0, 0, 0), "OF_satin", "#17181b", seg=24)
    m.lathe([(0.0, 0.088), (0.019, 0.088), (0.021, 0.1), (0.019, 0.15), (0.02, 0.2), (0.022, 0.215), (0.018, 0.228), (0.0, 0.23)], (0, 0, 0), "OF_satin", "#2a9d8f", seg=28)
    m.lathe([(0.0195, 0.12), (0.0225, 0.126), (0.0225, 0.185), (0.0195, 0.192)], (0, 0, 0), "OF_rubber", "#17181b", seg=28)
    m.box((0.01, 0.02, 0.006), (0, 0.112, 0.021), "OF_satin", "#e0a52a", r=0.002)
    m.box((0.004, 0.004, 0.002), (0, 0.205, 0.0212), "OF_glow", "#3ddc84", r=0.0)


@model("workshop")
def screw(m) -> None:
    """Vis cruciforme (tête à l'origine, tige vers −y)."""
    m.grounded = False
    m.lathe([(0.0, -0.009), (0.0016, -0.008), (0.0018, 0.0), (0.004, 0.0), (0.0042, 0.0012), (0.0034, 0.0026), (0.0, 0.003)], (0, 0, 0), "OF_chrome", STEEL, seg=12)
    for turn in (0, 90):
        m.box((0.0046, 0.0004, 0.001), (0, 0.003, 0), "OF_matte", "#0c0d0e", rot=(0, turn, 0), r=0.0)


@model("workshop")
def paste_tube(m) -> None:
    """Seringue de pâte thermique : la buse est à l'origine, le piston vers +y."""
    m.grounded = False
    m.lathe([(0.0, 0.0), (0.0014, 0.0), (0.0026, 0.014), (0.004, 0.016), (0.0085, 0.02), (0.0085, 0.066), (0.0, 0.066)], (0, 0, 0), "OF_satin", "#d5d8dc", seg=20)
    m.cyl(0.0088, 0.03, (0, 0.042, 0), "OF_satin", "#c0392b", seg=20, bevel=0.0004)
    m.box((0.032, 0.003, 0.014), (0, 0.067, 0), "OF_satin", "#d5d8dc", r=0.0014)
    m.cyl(0.0055, 0.024, (0, 0.08, 0), "OF_satin", "#2a2c30", seg=14)
    m.cyl(0.0095, 0.003, (0, 0.093, 0), "OF_satin", "#2a2c30", seg=20)
    m.text("PÂTE", 0.0065, (0, 0.042, 0.009), "OF_satin", "#ffffff", rot=(0, 0, 90), depth=0.0003)
