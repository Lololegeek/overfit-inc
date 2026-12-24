"""Devantures des boutiques : trois styles de travées (bois, métal, faïence),
enseignes en relief, enseignes drapeau, stores et vitrines des petits commerces.

Une travée fait 3 m de large (étirée en jeu), façade dans le plan z = 0, comme
les modules `fk_*` du kit d'immeuble qu'elle remplace."""

from __future__ import annotations

import math

from kit import shade
from make_shop_kebab import meat
from registry import model
from shop_kit import BLACK, DARK, INOX, PAPER, STEEL, bottle, garment, magazine, parcel, star

HALF = 1.5
GLASS_TOP = 2.44
FASCIA = 2.62
DOOR = 0.55
P = "Paint_satin"


def pillar(m, x: float, style: str) -> None:
    if style == "wood":
        m.box((0.22, FASCIA, 0.14), (x, FASCIA / 2, 0.03), P, "#f0f0f0", r=0.008)
        m.box((0.28, 0.22, 0.2), (x, 0.11, 0.05), P, "#d8d8d8", r=0.01)
        for s in (-1, 1):
            m.box((0.022, 1.9, 0.02), (x + s * 0.05, 1.32, 0.106), P, "#e2e2e2", r=0.008)
        m.box((0.022, 1.9, 0.02), (x, 1.32, 0.106), P, "#e2e2e2", r=0.008)
        m.box((0.27, 0.07, 0.19), (x, 2.36, 0.05), P, "#ffffff", r=0.012)
        m.side([(0.0, 0.0), (0.12, 0.02), (0.15, 0.1), (0.22, 0.2), (0.26, 0.3), (0.0, 0.3)], 0.2, (x, 2.66, 0.02), mat=P, color="#f4f4f4", r=0.01)
    elif style == "tile":
        for j in range(17):
            m.box((0.225, 0.146, 0.15), (x, 0.08 + 0.15 * j, 0.025), "OF_gloss", ("#f1ecdf", "#e9e3d2", "#f6f2e8")[j * 7 % 3] if j > 5 else ("#8a1f1a", "#9a2620")[j % 2], r=0.006, seg=1)
        m.box((0.21, FASCIA, 0.13), (x, FASCIA / 2, 0.02), "OF_concrete", "#cfc8b8", r=0.0)
    else:
        m.box((0.16, FASCIA, 0.16), (x, FASCIA / 2, 0.02), P, "#e8e8e8", r=0.006)
        m.box((0.03, FASCIA - 0.1, 0.02), (x, FASCIA / 2, 0.11), "OF_metal", STEEL, r=0.004)
        m.box((0.2, 0.12, 0.2), (x, 0.06, 0.03), "OF_metal", DARK, r=0.004)


def riser(m, x0: float, x1: float, style: str, top: float) -> None:
    w, mid = x1 - x0, (x0 + x1) / 2
    if style == "wood":
        m.box((w, top, 0.07), (mid, top / 2, -0.01), P, "#ececec", r=0.004)
        panels = max(1, round(w / 0.62))
        for k in range(panels):
            x = x0 + w * (k + 0.5) / panels
            m.box((w / panels - 0.12, top - 0.17, 0.02), (x, top / 2 + 0.01, 0.03), P, "#dcdcdc", r=0.012)
            m.box((w / panels - 0.24, top - 0.29, 0.025), (x, top / 2 + 0.01, 0.038), P, "#f4f4f4", r=0.012)
    elif style == "tile":
        cols, rows = max(1, round(w / 0.15)), round(top / 0.15)
        step = w / cols
        for i in range(cols):
            for j in range(rows):
                tone = "#a8261f" if (i + j) % 2 == 0 else "#f1ecdf"
                m.box((step - 0.005, top / rows - 0.005, 0.03), (x0 + step * (i + 0.5), top * (j + 0.5) / rows, 0.03), "OF_gloss", tone, r=0.003, seg=1)
        m.box((w, top, 0.05), (mid, top / 2, 0.0), "OF_concrete", "#cfc8b8", r=0.0)
    else:
        m.box((w, top, 0.06), (mid, top / 2, -0.01), P, "#d4d4d4", r=0.004)
        m.box((w, 0.02, 0.012), (mid, top * 0.55, 0.024), "OF_metal", STEEL, r=0.003)
    m.side([(-0.08, 0.0), (0.09, -0.012), (0.09, -0.04), (-0.08, -0.04)], w + 0.02, (mid, top + 0.045, 0.02), mat="OF_concrete" if style != "metal" else "OF_metal", color="#d8d2c4" if style != "metal" else STEEL, r=0.004)


def bay(m, x0: float, x1: float, style: str, riser_top: float) -> None:
    w, mid = x1 - x0, (x0 + x1) / 2
    frame = P if style != "metal" else "OF_metal"
    tone = "#f0f0f0" if style != "metal" else DARK
    base = riser_top + 0.045
    m.box((w - 0.01, GLASS_TOP - base, 0.012), (mid, (GLASS_TOP + base) / 2, -0.03), "OF_glass", "#dfeaea", r=0.0)
    for x in (x0 + 0.022, x1 - 0.022):
        m.box((0.044, GLASS_TOP - base, 0.07), (x, (GLASS_TOP + base) / 2, -0.02), frame, tone, r=0.006)
    for y in (base + 0.022, GLASS_TOP - 0.022):
        m.box((w, 0.044, 0.07), (mid, y, -0.02), frame, tone, r=0.006)
    if style == "wood" and w > 0.6:
        # Impostes à petits bois.
        m.box((w - 0.06, 0.035, 0.06), (mid, 2.02, -0.02), frame, tone, r=0.006)
        count = max(2, round(w / 0.32))
        for k in range(1, count):
            m.box((0.022, GLASS_TOP - 2.04, 0.045), (x0 + w * k / count, (GLASS_TOP + 2.03) / 2, -0.02), frame, tone, r=0.005)
    m.box((w, FASCIA - GLASS_TOP, 0.08), (mid, (FASCIA + GLASS_TOP) / 2, -0.02), P, "#e4e4e4", r=0.004)


def fascia(m, style: str) -> None:
    if style == "wood":
        m.box((HALF * 2, 0.38, 0.1), (0, FASCIA + 0.19, 0.02), P, "#ececec", r=0.0)
        m.side([(0.0, 0.0), (0.16, 0.0), (0.18, 0.03), (0.24, 0.05), (0.25, 0.09), (0.0, 0.11)], HALF * 2, (0, FASCIA + 0.36, 0.02), mat=P, color="#ffffff", r=0.0)
        for k in range(20):
            m.box((0.07, 0.045, 0.05), (-1.425 + 0.15 * k, FASCIA + 0.34, 0.1), P, "#f4f4f4", r=0.006, seg=1)
        m.box((HALF * 2, 0.03, 0.03), (0, FASCIA + 0.03, 0.08), P, "#ffffff", r=0.008)
    elif style == "tile":
        m.box((HALF * 2, 0.42, 0.12), (0, FASCIA + 0.21, 0.02), "OF_gloss", "#8a1f1a", r=0.0)
        m.box((HALF * 2, 0.035, 0.05), (0, FASCIA + 0.02, 0.09), "OF_chrome", STEEL, r=0.006)
        m.box((HALF * 2, 0.045, 0.2), (0, FASCIA + 0.43, 0.05), "OF_metal", DARK, r=0.004)
    else:
        m.box((HALF * 2, 0.44, 0.14), (0, FASCIA + 0.22, 0.02), P, "#d8d8d8", r=0.0)
        m.box((HALF * 2, 0.025, 0.02), (0, FASCIA + 0.012, 0.09), "OF_glow", "#f4fbff", r=0.0)
        m.box((HALF * 2, 0.05, 0.2), (0, FASCIA + 0.44, 0.04), "OF_metal", DARK, r=0.004)


def shop_bay(m, style: str, door: bool, closed: bool = False) -> None:
    m.grounded = False
    inner = HALF - (0.11 if style != "metal" else 0.08)
    for x in (-HALF, HALF):
        # Demi-pilier de chaque côté : deux travées voisines en font un entier.
        pillar(m, x, style)
    fascia(m, style)
    top = {"wood": 0.52, "tile": 0.6, "metal": 0.22}[style]
    if not door:
        for x0, x1 in ((-inner, 0.0), (0.0, inner)):
            riser(m, x0, x1, style, top)
            bay(m, x0, x1, style, top)
        return
    for x0, x1 in ((-inner, -DOOR), (DOOR, inner)):
        riser(m, x0, x1, style, top)
        bay(m, x0, x1, style, top)
    m.box((DOOR * 2, FASCIA - GLASS_TOP, 0.1), (0, (FASCIA + GLASS_TOP) / 2, -0.02), P, "#e4e4e4", r=0.004)
    m.box((DOOR * 2 + 0.1, 0.03, 0.34), (0, 0.015, 0.06), "OF_metal" if style == "metal" else "OF_concrete", "#a9a498", r=0.006)
    leaf(m, style, closed)


def leaf(m, style: str, closed: bool = False) -> None:
    """Vantail à poignée laiton : ouvert vers l'intérieur, ou fermé, store baissé."""
    w, h = DOOR * 2 - 0.07, GLASS_TOP - 0.04
    mat, tone = (P, "#f0f0f0") if style != "metal" else ("OF_metal", DARK)
    with m.push((-DOOR + 0.03, 0.02, -0.06), (0, 0 if closed else 78, 0)):
        for x in (0.045, w - 0.045):
            m.box((0.09, h, 0.045), (x, h / 2, 0), mat, tone, r=0.006)
        low = 0.75 if style == "wood" else 0.24
        for y, t in ((low / 2, low), (h - 0.05, 0.1)):
            m.box((w - 0.14, t, 0.045), (w / 2, y, 0), mat, tone, r=0.006)
        if style == "wood":
            for s in (-1, 1):
                m.box((w - 0.34, 0.42, 0.015), (w / 2, 0.42, s * 0.026), mat, "#dcdcdc", r=0.01)
        m.box((w - 0.16, h - low - 0.08, 0.01), (w / 2, (h + low) / 2 - 0.04, 0), "OF_glass", "#dfeaea", r=0.0)
        for s in (-1, 1):
            m.tube([(w - 0.075, 0.95, s * 0.02), (w - 0.075, 0.97, s * 0.075), (w - 0.075, 1.33, s * 0.075), (w - 0.075, 1.35, s * 0.02)], 0.011, "OF_brass", "#c9a050", seg=8)
        if closed:
            m.box((w - 0.16, h - low - 0.08, 0.006), (w / 2, (h + low) / 2 - 0.04, -0.03), "OF_fabric", "#cfc3a4", r=0.0)
        m.box((0.34, 0.15, 0.008), (w / 2, 1.5, 0.014), "OF_satin", "#8a1f1a" if closed else "#1f6b3f", r=0.002)
        m.text("FERMÉ" if closed else "OUVERT", 0.062, (w / 2, 1.515, 0.0185), "OF_satin", "#ffffff", depth=0.0004)
        m.text("(reviens hier)" if closed else "(on a oublié de fermer)", 0.021, (w / 2, 1.455, 0.0185), "OF_satin", "#ffffff", depth=0.0004)


@model("shopfronts")
def front_wood(m) -> None:
    shop_bay(m, "wood", False)


@model("shopfronts")
def front_wood_door(m) -> None:
    shop_bay(m, "wood", True)


@model("shopfronts")
def front_wood_closed(m) -> None:
    shop_bay(m, "wood", True, True)


@model("shopfronts")
def front_metal(m) -> None:
    shop_bay(m, "metal", False)


@model("shopfronts")
def front_metal_door(m) -> None:
    shop_bay(m, "metal", True)


@model("shopfronts")
def front_metal_closed(m) -> None:
    shop_bay(m, "metal", True, True)


@model("shopfronts")
def front_tile(m) -> None:
    shop_bay(m, "tile", False)


@model("shopfronts")
def front_tile_door(m) -> None:
    shop_bay(m, "tile", True)


# --- Grandes enseignes (posées sur le bandeau : origine au bas, dos en z = 0) ---


def gooseneck(m, x: float, y: float) -> None:
    """Applique col-de-cygne éclairant l'enseigne."""
    m.cyl(0.035, 0.02, (x, y, 0.02), "OF_metal", BLACK, axis="z", seg=16)
    m.tube([(x, y, 0.02), (x, y + 0.2, 0.1), (x, y + 0.24, 0.22), (x, y + 0.17, 0.32)], 0.011, "OF_metal", BLACK, seg=8, smooth=5)
    m.lathe([(0.1, -0.09), (0.095, -0.07), (0.03, 0.0), (0.02, 0.04), (0, 0.04)], (x, y + 0.17, 0.32), "OF_satin", BLACK, seg=22, rot=(24, 0, 0))
    m.ball(0.035, (x, y + 0.11, 0.3), "OF_glow", "#ffe2b0", seg=12)


@model("shopfronts")
def sign_kevin(m) -> None:
    m.grounded = False
    m.box((6.6, 0.78, 0.12), (0, 0.39, 0.08), "OF_metal", "#1b1e22", r=0.01)
    for y in (0.03, 0.75):
        m.box((6.6, 0.018, 0.018), (0, y, 0.145), "OF_glow", "#5dff9a", r=0.0)
    m.text("KÉVIN GPU", 0.62, (-0.75, 0.42, 0.17), "OF_glow", "#5dff9a", depth=0.03)
    m.text("OCCAZ", 0.24, (2.0, 0.52, 0.16), "OF_glow", "#ffffff", depth=0.012)
    m.text("PAS DE QUESTIONS", 0.12, (2.0, 0.26, 0.16), "OF_glow", "#9fe8ff", depth=0.008)
    for s in (-1, 1):
        x = s * 2.98
        m.torus(0.3, 0.02, (x, 0.39, 0.16), "OF_glow", "#5dff9a", axis="z", seg=36, ring=6)
        for k in range(7):
            m.box((0.22, 0.09, 0.012), (x + 0.145 * math.cos(k * 0.8976), 0.39 + 0.145 * math.sin(k * 0.8976), 0.16), "OF_satin", "#4a5058", rot=(26, 0, math.degrees(k * 0.8976)), r=0.003, seg=1)
        m.cyl(0.07, 0.05, (x, 0.39, 0.165), "OF_satin", DARK, axis="z", seg=24)


@model("shopfronts")
def sign_kebab(m) -> None:
    m.grounded = False
    m.box((7.0, 0.86, 0.2), (0, 0.43, 0.12), "OF_metal", "#8a1f1a", r=0.012)
    m.box((6.9, 0.76, 0.01), (0, 0.43, 0.222), "OF_glow", "#c98a1c", r=0.0)
    m.text("KEBAB DU PROMPT", 0.5, (-0.1, 0.5, 0.235), "OF_satin", "#a01812", depth=0.012)
    m.text("SAUCE GPU · SALADE TOMATE OIGNON TRANSFORMER", 0.13, (-0.1, 0.17, 0.23), "OF_satin", "#3a1a10", depth=0.004)
    for k in range(34):
        x = -3.4 + 0.206 * k
        for y in (0.0, 0.87):
            m.ball(0.022, (x, y, 0.23), "OF_glow", "#fff0b8" if k % 2 else "#ff7a3a", seg=8)
    for s in (-1, 1):
        meat(m, (s * 3.1, 0.12, 0.3), 0.14, 0.55)


@model("shopfronts")
def sign_tabac(m) -> None:
    m.grounded = False
    m.box((6.7, 0.66, 0.08), (0, 0.33, 0.06), "OF_oak", "#6a2018", r=0.01)
    for y in (0.03, 0.63):
        m.box((6.74, 0.035, 0.12), (0, y, 0.07), "OF_brass", "#c9a050", r=0.008)
    m.text("TABAC", 0.5, (-2.2, 0.35, 0.115), "OF_brass", "#ffcf6a", depth=0.018)
    m.text("PRESSE · BLOCKCHAIN", 0.29, (0.95, 0.41, 0.11), "OF_brass", "#ffcf6a", depth=0.012)
    m.text("jeux à gratter, regrets à encaisser", 0.13, (0.95, 0.17, 0.105), "OF_satin", "#f4e2c0", depth=0.003)
    for x in (-2.6, -0.9, 0.9, 2.6):
        gooseneck(m, x, 0.78)


@model("shopfronts")
def sign_reviews(m) -> None:
    m.grounded = False
    m.box((6.7, 0.68, 0.08), (0, 0.34, 0.06), "OF_satin", "#3c2160", r=0.012)
    m.box((6.6, 0.58, 0.02), (0, 0.34, 0.1), "OF_satin", "#4c2b78", r=0.008)
    m.text("Faux Avis & Fils", 0.46, (-1.05, 0.36, 0.125), "OF_brass", "#ffcf6a", depth=0.016)
    for k in range(5):
        star(m, 0.17, (1.3 + 0.4 * k, 0.42, 0.13), "OF_glow", "#ffb52a", 0.03)
    m.text("DEPUIS 1987", 0.12, (2.1, 0.14, 0.115), "OF_brass", "#ffcf6a", depth=0.006)
    for x in (-2.4, -0.4, 2.1):
        gooseneck(m, x, 0.8)


@model("shopfronts")
def sign_parcels(m) -> None:
    m.grounded = False
    m.box((8.6, 0.82, 0.16), (0, 0.41, 0.1), "OF_metal", "#d95f0a", r=0.012)
    m.tile(8.5, 0.72, (0, 0.41, 0.1815), "OF_glow", "#b34a06")
    m.text("ALIBUBBA", 0.6, (-1.5, 0.43, 0.2), "OF_glow", "#ffffff", depth=0.022)
    m.text("POINT RELAIS", 0.28, (1.95, 0.54, 0.19), "OF_glow", "#fff1d6", depth=0.01)
    m.text("OUVERT 25H/24", 0.17, (1.95, 0.22, 0.19), "OF_glow", "#ffd84a", depth=0.008)
    for s in (-1, 1):
        parcel(m, (0.5, 0.44, 0.34), (s * 3.75, 0.2, 0.28), s * 14, "#c4a27a", 1)
    for k in range(5):
        m.box((0.28 - 0.04 * k, 0.03, 0.01), (3.28 - 0.02 * k, 0.28 + 0.08 * k, 0.185), "OF_glow", "#ffffff", r=0.0)


@model("shopfronts")
def sign_pressing(m) -> None:
    m.grounded = False
    m.box((6.7, 0.7, 0.08), (0, 0.35, 0.06), "OF_gloss", "#fdf3f6", r=0.03, seg=4)
    m.box((6.72, 0.04, 0.1), (0, 0.05, 0.07), "OF_gloss", "#f15bb5", r=0.01)
    m.text("Pressing Éclat", 0.5, (-0.9, 0.4, 0.115), "OF_satin", "#d8388f", depth=0.02)
    m.text("SERVEURS · COSTUMES · ÂMES", 0.15, (2.05, 0.42, 0.105), "OF_satin", "#6a3a58", depth=0.004)
    for k in range(16):
        a = k * 2.4
        x, y, r = -3.0 + 0.34 * math.cos(a) * (k / 16) ** 0.5 + 0.1, 0.42 + 0.36 * math.sin(a) * (k / 16) ** 0.5, 0.035 + 0.055 * ((k * 7) % 5) / 5
        m.ball(r, (x, y, 0.14), "OF_glass_blue", "#a9e4f4", seg=14)
    m.torus(0.06, 0.014, (1.05, 0.64, 0.13), "OF_chrome", STEEL, axis="z", seg=20, ring=8, arc=270)
    m.tube([(0.72, 0.42, 0.13), (1.05, 0.58, 0.13), (1.38, 0.42, 0.13), (0.72, 0.42, 0.13)], 0.014, "OF_chrome", STEEL, seg=8)


@model("shopfronts")
def sign_buzz(m) -> None:
    m.grounded = False
    m.box((7.5, 0.05, 0.05), (0, 0.06, 0.08), "OF_metal", BLACK, r=0.006)
    tones = ("#ffd21f", "#ff4a9a", "#ffd21f", "#59d8ff")
    for k, letter in enumerate("BUZZ"):
        with m.push((-3.1 + 0.62 * k, 0.5, 0.14), (0, 0, (3, -5, 4, -3)[k])):
            m.text(letter, 0.92, (0, 0, 0), "OF_satin", shade(tones[k], 0.55), depth=0.07)
            m.text(letter, 0.92, (0, 0, 0.075), "OF_glow", tones[k], depth=0.004)
    m.text("& BUZZWORDS", 0.46, (1.15, 0.52, 0.13), "OF_satin", "#f6f3ea", depth=0.05)
    m.text("AGENCE DE COM' · SYNERGIE · PIVOTS EXPRESS", 0.135, (1.15, 0.19, 0.1), "OF_satin", "#f6f3ea", depth=0.02)
    # L'abeille de la maison.
    with m.push((3.3, 0.62, 0.22), (0, -20, 12)):
        for k in range(5):
            r = (0.1, 0.17, 0.19, 0.16, 0.09)[k]
            m.ball((0.13, r * 2, r * 2), (-0.2 + 0.1 * k, 0, 0), "OF_satin", ("#1b1b1d", "#ffd21f")[k % 2], seg=20)
        m.ball(0.12, (0.32, 0.03, 0), "OF_satin", "#ffd21f", seg=20)
        for s in (-1, 1):
            m.ball((0.02, 0.05, 0.035), (0.42, 0.06, s * 0.05), "OF_gloss", BLACK, seg=10)
            m.ball((0.24, 0.36, 0.02), (-0.02, 0.28, s * 0.1), "OF_glass", "#dcf2ff", rot=(s * 24, 0, 18), seg=16)
            m.tube([(0.36, 0.12, s * 0.04), (0.42, 0.24, s * 0.07), (0.5, 0.26, s * 0.08)], 0.008, "OF_satin", BLACK, seg=6)


# --- Enseignes drapeau (origine sur le mur, dépassent vers +z) -------------------


def bracket(m, reach: float, y: float = 0.0) -> None:
    m.box((0.1, 0.34, 0.02), (0, y - 0.05, 0.01), "OF_metal", BLACK, r=0.006)
    m.tube([(0, y, 0.0), (0, y, reach)], 0.013, "OF_metal", BLACK, seg=8)
    m.tube([(0, y - 0.18, 0.02), (0, y - 0.13, reach * 0.3), (0, y, reach * 0.55)], 0.009, "OF_metal", BLACK, seg=8, smooth=5)


@model("shopfronts")
def blade_tabac(m) -> None:
    """La carotte rouge des buralistes."""
    m.grounded = False
    bracket(m, 0.42, 0.55)
    with m.push((0, 0, 0.5), (0, 90, 0)):
        outline = [(0, -0.72), (0.27, -0.24), (0.27, 0.24), (0, 0.72), (-0.27, 0.24), (-0.27, -0.24)]
        m.extrude(outline, 0.15, (0, 0, 0), "OF_metal", "#7d1512", r=0.012)
        for s in (-1, 1):
            m.extrude([(x * 0.9, y * 0.9) for x, y in outline], 0.004, (0, 0, s * 0.077), "OF_glow", "#c8241c", r=0.0)
            m.text("TABAC", 0.14, (0, 0, s * 0.081), "OF_glow", "#ffffff", rot=(0, 0 if s > 0 else 180, 0), depth=0.002)


@model("shopfronts")
def blade_kebab(m) -> None:
    """Broche suspendue au-dessus du trottoir."""
    m.grounded = False
    bracket(m, 0.62, 0.52)
    meat(m, (0, -0.45, 0.6), 0.2, 0.75)
    m.cyl(0.24, 0.03, (0, -0.47, 0.6), "OF_chrome", STEEL, seg=28)
    m.torus(0.26, 0.012, (0, -0.47, 0.6), "OF_glow", "#ffb03a", seg=32, ring=6)


def round_blade(m, face: str, rim: str, draw) -> None:
    m.grounded = False
    bracket(m, 0.45, 0.42)
    with m.push((0, 0, 0.5), (0, 90, 0)):
        m.cyl(0.38, 0.1, (0, 0, 0), "OF_metal", rim, axis="z", seg=44, bevel=0.01)
        for s in (-1, 1):
            with m.push((0, 0, s * 0.0515), (0, 0 if s > 0 else 180, 0)):
                m.cyl(0.35, 0.003, (0, 0, 0), "OF_glow", face, axis="z", seg=44, bevel=0)
                draw()


@model("shopfronts")
def blade_kevin(m) -> None:
    def chip() -> None:
        m.box((0.3, 0.3, 0.02), (0, 0, 0.01), "OF_satin", "#17181a", r=0.012)
        m.text("GPU", 0.12, (0, 0, 0.021), "OF_glow", "#5dff9a", depth=0.002)
        for k in range(5):
            for s in (-1, 1):
                m.box((0.022, 0.06, 0.01), (-0.11 + 0.055 * k, s * 0.18, 0.006), "OF_brass", "#c9a050", r=0.0)
                m.box((0.06, 0.022, 0.01), (s * 0.18, -0.11 + 0.055 * k, 0.006), "OF_brass", "#c9a050", r=0.0)
    round_blade(m, "#1f8f52", "#1b1e22", chip)


@model("shopfronts")
def blade_parcels(m) -> None:
    def box() -> None:
        with m.push((0, -0.16, 0.0), scale=1.0):
            m.box((0.36, 0.3, 0.05), (0, 0.15, 0.02), "OF_cardboard", "#d8b588", r=0.006)
            m.box((0.06, 0.3, 0.052), (0, 0.15, 0.021), "OF_satin", "#ffffff", r=0.0)
            m.tube([(-0.08, 0.1, 0.05), (0, 0.05, 0.05), (0.08, 0.1, 0.05)], 0.009, "OF_satin", "#1b1b1d", seg=6, smooth=5)
    round_blade(m, "#d96a14", "#7a3606", box)


@model("shopfronts")
def blade_pressing(m) -> None:
    def hanger() -> None:
        m.torus(0.05, 0.013, (0, 0.17, 0.012), "OF_satin", "#d8388f", axis="z", seg=20, ring=8, arc=270)
        m.tube([(-0.24, -0.08, 0.012), (0, 0.09, 0.012), (0.24, -0.08, 0.012), (-0.24, -0.08, 0.012)], 0.013, "OF_satin", "#d8388f", seg=8)
        m.text("ÉCLAT", 0.1, (0, -0.19, 0.004), "OF_satin", "#6a3a58", depth=0.004)
    round_blade(m, "#dcd2d6", "#f15bb5", hanger)


@model("shopfronts")
def blade_reviews(m) -> None:
    m.grounded = False
    bracket(m, 0.45, 0.42)
    with m.push((0, 0, 0.52), (0, 90, 0)):
        star(m, 0.44, (0, 0, 0), "OF_brass", "#e3b23c", 0.09)
        for s in (-1, 1):
            star(m, 0.34, (0, 0, s * 0.05), "OF_glow", "#e09a1c", 0.006)
            m.text("5/5", 0.17, (0, -0.01, s * 0.055), "OF_satin", "#3c2160", rot=(0, 0 if s > 0 else 180, 0), depth=0.004)


@model("shopfronts")
def blade_buzz(m) -> None:
    def words() -> None:
        m.text("BZZ", 0.24, (0, 0.03, 0.004), "OF_satin", "#1b1b1d", depth=0.006)
        m.text("(sérieux)", 0.08, (0, -0.15, 0.004), "OF_satin", "#1b1b1d", depth=0.003)
    round_blade(m, "#d8b61a", "#1b1b1d", words)


# --- Stores ---------------------------------------------------------------------


@model("shopfronts")
def shop_awning(m) -> None:
    """Store banne rayé d'une travée (2,64 m), lambrequin festonné."""
    m.grounded = False
    top = [(0.02, 0.0), (0.4, -0.13), (0.8, -0.29), (1.12, -0.44)]
    count = 11
    w = 2.62 / count
    for k in range(count):
        x = -1.31 + w * (k + 0.5)
        mat, tone = ("Paint_fabric", "#f2f2f2") if k % 2 == 0 else ("OF_fabric", "#efe9dc")
        m.loft([[(x - w / 2, y, z), (x + w / 2, y, z), (x + w / 2, y - 0.008, z), (x - w / 2, y - 0.008, z)] for z, y in top], mat=mat, color=tone, sharp=50)
        flap = [(-w / 2, 0.0), (w / 2, 0.0), (w / 2, -0.13), (w * 0.35, -0.175), (0.0, -0.195), (-w * 0.35, -0.175), (-w / 2, -0.13)]
        m.extrude(flap, 0.006, (x, -0.44, 1.122), mat, tone, r=0.0)
    m.cyl(0.05, 2.66, (0, 0.0, 0.03), "OF_metal", STEEL, axis="x", seg=14, bevel=0)
    m.cyl(0.018, 2.66, (0, -0.45, 1.112), "OF_metal", STEEL, axis="x", seg=10, bevel=0)
    for x in (-1.24, 1.24):
        m.tube([(x, -0.42, 0.03), (x, -0.28, 0.56), (x, -0.45, 1.1)], 0.014, "OF_metal", STEEL, seg=8)


# --- Vitrines peu profondes des petits commerces voisins ---------------------------


def niche(m, wall: str, floor: str = "#b98a5a") -> None:
    """Fond, plancher et néon d'une vitrine de 2,7 × 2 m sur 34 cm."""
    m.grounded = False
    m.box((2.8, 2.0, 0.02), (0, 1.5, -0.36), "OF_satin", wall, r=0.0)
    m.box((2.8, 0.04, 0.36), (0, 0.52, -0.2), "OF_oak", floor, r=0.0)
    m.tile(2.7, 0.05, (0, 2.42, -0.22), "OF_glow", "#fff1d0", rot=(90, 0, 0))


@model("shopfronts")
def niche_bakery(m) -> None:
    niche(m, "#ead9b8")
    for j in range(2):
        y = 0.92 + 0.48 * j
        m.box((2.6, 0.025, 0.24), (0, y, -0.24), "OF_oak", "#b98a5a", r=0.0)
        for k in range(11 - j * 2):
            x = -1.15 + (0.23 if j == 0 else 0.28) * k
            if j == 0:
                m.ball((0.19, 0.12, 0.17), (x, y + 0.065, -0.24), "OF_matte", ("#c98a45", "#b87434", "#d8a05a")[k % 3], seg=12)
            else:
                m.torus(0.06, 0.028, (x, y + 0.04, -0.24), "OF_matte", ("#c98a45", "#e8a0b8", "#6a3a22")[k % 3], seg=14, ring=7)
    for k in range(9):
        m.ball((0.07, 0.62, 0.07), (-1.0 + 0.09 * k, 0.86, -0.24 + 0.03 * (k % 2)), "OF_matte", ("#d09a54", "#c08442")[k % 2], rot=(-8, 0, (k * 7) % 9 - 4), seg=10)
    m.box((0.85, 0.26, 0.24), (-0.65, 0.67, -0.2), "OF_planks", "#a98058", r=0.004)
    m.cyl(0.2, 0.2, (0.75, 0.64, -0.2), "OF_gloss", "#f8e8ee", seg=28)
    m.cyl(0.14, 0.16, (0.75, 0.82, -0.2), "OF_gloss", "#f8e8ee", seg=28)
    m.ball(0.035, (0.75, 0.93, -0.2), "OF_gloss", "#c23b34", seg=12)
    m.text("PAIN COMPILÉ SUR PLACE", 0.12, (0, 2.15, -0.345), "OF_satin", "#7a3d1c", depth=0.004)


@model("shopfronts")
def niche_books(m) -> None:
    niche(m, "#3a4a3f")
    for j in range(3):
        y = 0.56 + 0.52 * j
        m.box((2.6, 0.025, 0.24), (0, y, -0.24), "OF_oak", "#8a6238", r=0.0)
        x = -1.25
        while x < 1.2:
            w = m.random.uniform(0.025, 0.055)
            h = m.random.uniform(0.2, 0.3)
            if m.random.random() < 0.06:
                magazine(m, (x + 0.12, y + 0.17, -0.18), (-10, 0, 0), "#7d1f22", "ROMAN", "#ffd84a", 0.2, 0.28)
                x += 0.26
                continue
            m.box((w, h, 0.17), (x + w / 2, y + 0.013 + h / 2, -0.25), "OF_matte", m.random.choice(("#7d1f22", "#24406a", "#c9a050", "#3f6b4a", "#e9e2cf", "#5a2f86", "#26282c")), r=0.0)
            m.tile(w * 0.7, 0.02, (x + w / 2, y + 0.013 + h * 0.8, -0.1635), "OF_brass", "#c9a050")
            x += w + 0.002
    m.text("LIBRAIRIE « TIMEOUT »", 0.11, (0, 2.24, -0.345), "OF_brass", "#ffcf6a", depth=0.004)


@model("shopfronts")
def niche_clothes(m) -> None:
    niche(m, "#e8e2ee", "#d8d2c8")
    for k, (x, kind, tone) in enumerate(((-1.0, "robe", "#c2476e"), (-0.35, "costume", "#2a3348"), (0.35, "manteau", "#c9a050"), (1.0, "robe", "#2f7f8a"))):
        garment(m, (x, 2.18, -0.22), kind, tone, 0)
        m.box((0.34, 0.12, 0.24), (x, 0.6, -0.2), "OF_satin", ("#ffd84a", "#f15bb5", "#59c8d8", "#7dbf6a")[k], r=0.01)
    m.cyl(0.012, 2.6, (0, 2.19, -0.22), "OF_chrome", STEEL, axis="x", seg=10)
    m.text("SOLDES JUSQU'À -0 %", 0.13, (0, 2.32, -0.345), "OF_satin", "#c23b34", depth=0.004)


@model("shopfronts")
def niche_flowers(m) -> None:
    niche(m, "#dfe9d8")
    for k in range(11):
        x, step = -1.2 + 0.24 * k, k % 2
        y, z = 0.54 + 0.34 * step, -0.16 - 0.1 * step
        if step:
            m.box((0.24, 0.34, 0.16), (x, y - 0.17, z), "OF_planks", "#b89468", r=0.0)
        m.lathe([(0, 0), (0.06, 0), (0.09, 0.2), (0.08, 0.2), (0.055, 0.02), (0, 0.02)], (x, y, z), "OF_metal", ("#9aa79a", "#c9cdd1")[step], seg=14)
        tone = ("#e8486a", "#ffd23f", "#f4f1ea", "#b06ad8", "#ff8a4a")[k % 5]
        for q in range(9):
            a, r = q * 2.4, 0.035 * math.sqrt(q)
            px, pz, py = x + r * math.cos(a), z + r * math.sin(a) * 0.7, y + 0.42 - 0.012 * q
            m.tube([(x, y + 0.1, z), (px, py, pz)], 0.004, "OF_leaf", "#4f7d33", seg=4)
            m.ball((0.062, 0.042, 0.062), (px, py, pz), "OF_leaf", tone, seg=8)
            m.ball(0.013, (px, py + 0.016, pz + 0.01), "OF_leaf", "#ffd84a", seg=6)
    m.text("FLEURS (ALÉATOIRES)", 0.13, (0, 2.0, -0.345), "OF_satin", "#3f6b4a", depth=0.004)


@model("shopfronts")
def niche_hardware(m) -> None:
    niche(m, "#c9bfa8")
    for j in range(3):
        y = 0.56 + 0.55 * j
        m.box((2.6, 0.025, 0.24), (0, y, -0.24), "OF_metal", STEEL, r=0.0)
        for k in range(9):
            x = -1.15 + 0.285 * k
            if (k + j) % 3 == 0:
                m.cyl(0.085, 0.19, (x, y + 0.11, -0.22), "OF_metal", ("#c23b34", "#2f7fd0", "#e2b63a", "#3f8f52")[(k + j) % 4], seg=18)
                m.cyl(0.088, 0.02, (x, y + 0.2, -0.22), "OF_chrome", STEEL, seg=18)
            elif (k + j) % 3 == 1:
                parcel(m, (0.2, 0.16, 0.18), (x, y + 0.013, -0.22), 8, "#c4a27a", 0)
            else:
                bottle(m, (x - 0.05, y + 0.013, -0.22), "#3f8f52", "#ffd84a", 0.25, 0.034)
                bottle(m, (x + 0.05, y + 0.013, -0.22), "#c23b34", "#26282c", 0.25, 0.034)
    m.text("QUINCAILLERIE DU BUG", 0.11, (0, 2.26, -0.345), "OF_satin", "#26282c", depth=0.004)
