"""Habitacle de la voiture de la boîte, vu de l'intérieur : il remplace la
carrosserie quand on est au volant (sur écran comme dans le casque). Même repère
que `car_body` : avant vers +z, conducteur à gauche (+x).

Les garnitures sont des surfaces tendues sur un filet de points puis subdivisées
(`sheet`, `pad`), et l'ombrage de chaque sommet est calculé sur tout l'habitacle :
c'est lui qui donne la profondeur, même sans ombres en temps réel."""

from __future__ import annotations

import math

from kit import shade, smooth_path
from registry import model

BLACK = "#33353d"
SOFT = "#4a4d57"
TRIM = "#868b97"
LINER = "#dcd8ce"
SEAT = "#42454f"
SEAT_CLOTH = "#a4a7b2"
THREAD = "#8f7ae8"
AMBIENT = "#5230e0"

DRIVER = 0.36
DIAL_X = 0.112
DIAL_R = 0.056
SWEEP = 120.0


def _bump(x: float) -> float:
    """1 au milieu de la casquette des compteurs, 0 ailleurs, en douceur."""
    t = abs(x - DRIVER) / 0.245
    return 0.0 if t >= 1.0 else (1.0 - t ** 5) ** 1.6


def _rounded(width: float, height: float, r: float, steps: int = 4) -> list:
    """Contour (x, y) d'un rectangle à coins ronds."""
    points = []
    for cx, cy, start in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(steps + 1):
            a = math.radians(start + 90 * k / steps)
            points.append((cx * (width / 2 - r) + r * math.cos(a), cy * (height / 2 - r) + r * math.sin(a)))
    return points


# --- Planche de bord -----------------------------------------------------------------------


def _dash(m) -> None:
    stations = [0.785, 0.72, 0.655, 0.61, 0.585, 0.555, 0.5, 0.43, 0.36, 0.29, 0.22, 0.165, 0.135, 0.11, 0.05, -0.06, -0.2, -0.38, -0.55, -0.68, -0.785]
    # Dessus rembourré : du pare-brise jusqu'à la lèvre, qui se relève en casquette.
    rows = []
    for x in stations:
        b = _bump(x)
        bow = 0.02 * (x / 0.785) ** 2
        rows.append([(x, 0.9, 1.0), (x, 0.918, 0.86), (x, 0.926 + 0.02 * b, 0.68), (x, 0.931 + 0.062 * b, 0.53),
                     (x, 0.93 + 0.093 * b, 0.42 - 0.035 * b + bow), (x, 0.918 + 0.1 * b, 0.372 - 0.045 * b + bow),
                     (x, 0.896 + 0.105 * b, 0.36 - 0.035 * b + bow), (x, 0.882 + 0.107 * b, 0.378 - 0.02 * b + bow),
                     (x, 0.875 + 0.11 * b, 0.405 + 0.04 * b + bow)])
    m.sheet(rows, "OF_vinyl", SOFT, facing=(0, 1, -0.4))
    # Surpiqûres : une couture double court le long de la lèvre.
    for shift in (0.0, 0.0075):
        m.stitches([(x, 0.9305 + 0.0925 * _bump(x) + 0.0014 - shift * 0.05, 0.436 - 0.028 * _bump(x) + 0.02 * (x / 0.785) ** 2 + shift)
                    for x in [0.74 - 0.04 * k for k in range(38)]], THREAD, smooth=2)
    # Bandeau décoratif satiné et filet lumineux.
    band, line = [], []
    for x in stations:
        bow = 0.02 * (x / 0.785) ** 2
        band.append([(x, 0.874, 0.402 + bow), (x, 0.866, 0.389 + bow), (x, 0.845, 0.384 + bow), (x, 0.82, 0.386 + bow), (x, 0.812, 0.398 + bow)])
        line.append((x, 0.8105, 0.3945 + bow))
    m.sheet(band, "OF_satin", TRIM, facing=(0, 0, -1), level=1)
    m.tube(line, 0.0022, "OF_glow", AMBIENT, seg=6)
    # Bas de planche, plus sombre, qui rentre vers les pieds.
    low = []
    for x in stations:
        bow = 0.02 * (x / 0.785) ** 2
        knee = 0.018 * math.exp(-((x - DRIVER) / 0.2) ** 2)
        low.append([(x, 0.81, 0.402 + bow), (x, 0.795, 0.394 + bow), (x, 0.74, 0.398 + bow), (x, 0.66, 0.416 + bow - knee),
                    (x, 0.57, 0.452 + bow - knee), (x, 0.515, 0.5 + bow), (x, 0.505, 0.6), (x, 0.52, 0.72)])
    m.sheet(low, "OF_vinyl", BLACK, facing=(0, -0.2, -1), level=1)
    # Boîte à gants : couvercle bombé posé dans son joint.
    m.box((0.5, 0.2, 0.012), (-0.46, 0.665, 0.4245), "OF_piano", "#08080a", r=0.005, rot=(-15, 0, 0))
    m.pad((0.488, 0.188, 0.034), (-0.46, 0.665, 0.4225), "OF_vinyl", SOFT, rot=(-15, 0, 0), n=8, square=9)
    m.pad((0.12, 0.02, 0.016), (-0.46, 0.733, 0.386), "OF_satin", TRIM, rot=(-15, 0, 0), n=4, square=5)
    m.text("AIRBAG", 0.013, (-0.62, 0.897, 0.3735), "OF_satin", "#565a64", rot=(8, 180, 0), depth=0.0004)
    for x in (0.7, -0.7):
        _round_vent(m, x)
    # Grille de désembuage au pied du pare-brise.
    m.box((1.3, 0.004, 0.05), (0, 0.9145, 0.9), "OF_vinyl", "#17181c", r=0.0, rot=(7, 0, 0))
    for k in range(66):
        m.box((0.007, 0.004, 0.042), (-0.62 + k * 0.0191, 0.9165, 0.9), "OF_vinyl", "#3a3c43", r=0.0, rot=(7, 0, 0))


def _round_vent(m, x: float) -> None:
    """Aérateur rond façon turbine, au bout du bandeau."""
    with m.push(at=(x, 0.84, 0.398), rot=(6, 180, 0)):
        m.lathe([(0.0, -0.03), (0.034, -0.03), (0.037, 0.012), (0.043, 0.02), (0.047, 0.018), (0.049, 0.0), (0.049, -0.012)], (0, 0, 0),
                "OF_piano", "#101116", seg=36, rot=(90, 0, 0))
        m.torus(0.0455, 0.0022, (0, 0, 0.0195), "OF_chrome", "#c9ced6", axis="z", seg=40, ring=8)
        for k in range(8):
            m.box((0.0035, 0.032, 0.02), (0.018 * math.sin(k * math.pi / 4), 0.018 * math.cos(k * math.pi / 4), -0.002), "OF_satin",
                  "#6c707b", r=0.001, rot=(0, 24, -45 * k))
        m.lathe([(0.0, -0.01), (0.0095, -0.01), (0.0095, 0.013), (0.006, 0.0172), (0.0, 0.018)], (0, 0, 0), "OF_satin", TRIM, seg=20, rot=(90, 0, 0))


def _flat_vent(m, x: float, y: float, z: float, width: float, height: float, tilt: float) -> None:
    """Aérateur rectangulaire : cadre, volets inclinés et molette."""
    with m.push(at=(x, y, z), rot=(tilt, 180, 0)):
        m.extrude(_rounded(width, height, 0.01), 0.03, (0, 0, -0.0185), "OF_piano", "#0a0b0d", r=0.001)
        outline = _rounded(width, height, 0.01, 5)
        m.tube([(px, py, 0.0) for px, py in outline], 0.0034, "OF_piano", "#15161a", seg=8, closed=True)
        m.tube([(px * 0.985, py * 0.965, 0.0028) for px, py in outline], 0.0011, "OF_chrome", "#c9ced6", seg=6, closed=True)
        count = 5
        for k in range(count):
            m.box((width - 0.014, 0.0022, 0.02), (0, (k - (count - 1) / 2) * (height - 0.016) / count, -0.0065), "OF_satin", "#80848f", r=0.0008,
                  rot=(20, 0, 0), seg=1)
        m.pad((0.011, height * 0.4, 0.009), (width * 0.2, 0, 0.004), "OF_satin", TRIM, n=3, square=4)


def _dial(m, x: float, numbers: list, unit: str, red_from: float) -> None:
    """Cadran rond face au conducteur : 240° de graduations, zéro en bas à gauche."""
    m.lathe([(0.0, -0.001), (DIAL_R * 0.72, -0.001), (DIAL_R * 0.74, 0.001), (DIAL_R, 0.001)], (x, 0, 0), "OF_matte", "#12141b", seg=48, rot=(90, 0, 0))
    m.lathe([(DIAL_R - 0.001, 0.001), (DIAL_R, 0.012), (DIAL_R + 0.003, 0.0145), (DIAL_R + 0.006, 0.012), (DIAL_R + 0.007, 0.0)], (x, 0, 0),
            "OF_chrome", "#aeb4be", seg=48, rot=(90, 0, 0))
    steps = (len(numbers) - 1) * 5
    for k in range(steps + 1):
        share = k / steps
        a = math.radians(SWEEP - 2 * SWEEP * share)
        big = k % 5 == 0
        long = 0.0085 if big else 0.0048
        r = DIAL_R - 0.004 - long / 2
        color = "#ff4538" if share >= red_from else "#f2f4ff"
        m.box((0.0015 if big else 0.0007, long, 0.0005), (x - math.sin(a) * r, math.cos(a) * r, 0.0017), "OF_glow", color, r=0.0, rot=(0, 0, math.degrees(a)))
        if big:
            r = DIAL_R - 0.0205
            m.text(numbers[k // 5], 0.0118, (x - math.sin(a) * r, math.cos(a) * r, 0.0014), "OF_glow", color, depth=0.0003)
    m.text(unit, 0.0056, (x, 0.0175, 0.0014), "OF_glow", "#8f96ad", depth=0.0003)


def _cluster(m) -> None:
    """Combiné : deux cadrans creusés, l'écran entre les deux, sous la casquette."""
    with m.push(at=(DRIVER, 0.922, 0.402), rot=(-16, 180, 0)):
        m.extrude(_rounded(0.4, 0.14, 0.04), 0.02, (0, 0, -0.012), "OF_piano", "#08090c", r=0.002)
        _dial(m, -DIAL_X, [str(20 * k) for k in range(5)], "km/h", red_from=1.1)
        _dial(m, DIAL_X, [str(k) for k in range(7)], "x1000 tr/min", red_from=0.8)
        m.extrude(_rounded(0.094, 0.1, 0.008), 0.004, (0, 0, -0.0005), "OF_piano", "#0c0e15", r=0.001)
        m.text("km/h", 0.0068, (0, -0.0115, 0.0018), "OF_glow", "#8f96ad", depth=0.0003)
        m.box((0.076, 0.0005, 0.0004), (0, -0.02, 0.0018), "OF_glow", "#3a3560", r=0.0)
        m.text("VOYANT MOTEUR", 0.0058, (0, -0.0275, 0.0018), "OF_glow", "#ff9a2a", depth=0.0003)
        m.text("(il est décoratif)", 0.0046, (0, -0.0355, 0.0018), "OF_glow", "#7c8194", depth=0.0003)
        m.text("autonomie : 12 prompts", 0.0048, (0, 0.036, 0.0018), "OF_glow", "#7df3ff", depth=0.0003)


def _screen(m) -> None:
    """Écran central posé en tablette, avec sa carte."""
    with m.push(at=(-0.05, 0.905, 0.335), rot=(-9, 180, 0)):
        m.extrude(_rounded(0.292, 0.166, 0.012), 0.011, (0, 0, -0.006), "OF_piano", "#0b0c10", r=0.003, seg=3)
        m.tube([(x, y, -0.006) for x, y in _rounded(0.294, 0.168, 0.013, 5)], 0.0018, "OF_satin", TRIM, seg=6, closed=True)
        m.pad((0.12, 0.09, 0.05), (0, -0.02, -0.034), "OF_vinyl", BLACK, n=4)
        glow = 0.0002
        m.tile(0.272, 0.146, (0, 0, glow), "OF_glow", "#0e1119")
        # Carte : pâtés de maisons, rues, itinéraire.
        blocks = [(-0.112, 0.045, 0.03, 0.026), (-0.075, 0.045, 0.028, 0.026), (-0.02, 0.045, 0.044, 0.026), (-0.112, 0.006, 0.03, 0.036),
                  (-0.075, 0.006, 0.028, 0.036), (-0.02, 0.006, 0.044, 0.036), (-0.112, -0.04, 0.03, 0.038), (-0.075, -0.04, 0.028, 0.038),
                  (-0.02, -0.04, 0.044, 0.038)]
        for i, (x, y, w, h) in enumerate(blocks):
            m.tile(w, h, (x, y, glow + 0.0002), "OF_glow", "#1c4a3a" if i == 3 else "#1d222f")
        m.box((0.0042, 0.066, 0.0002), (-0.051, -0.0285, glow + 0.0004), "OF_glow", AMBIENT, r=0.0)
        m.box((0.05, 0.0042, 0.0002), (-0.028, 0.0275, glow + 0.0004), "OF_glow", AMBIENT, r=0.0)
        m.box((0.0042, 0.034, 0.0002), (-0.051, 0.0128, glow + 0.0004), "OF_glow", AMBIENT, r=0.0)
        m.extrude([(0, 0.008), (0.0058, -0.006), (0, -0.0028), (-0.0058, -0.006)], 0.0004, (-0.051, -0.045, glow + 0.0008), "OF_glow", "#ffffff", r=0.0)
        # Colonne de droite : heure du GPS, musique, réglages.
        m.tile(0.098, 0.146, (0.087, 0, glow + 0.0003), "OF_glow", "#161a27")
        m.text("OVERFIT DRIVE", 0.0088, (0.087, 0.058, glow + 0.0005), "OF_glow", "#a693ff", depth=0.0003)
        m.text("tout droit", 0.0125, (0.087, 0.0375, glow + 0.0005), "OF_glow", "#ffffff", depth=0.0003)
        m.text("arrivée : un jour", 0.0074, (0.087, 0.0255, glow + 0.0005), "OF_glow", "#8f96ad", depth=0.0003)
        m.tile(0.084, 0.05, (0.087, -0.012, glow + 0.0005), "OF_glow", "#232a3d")
        m.tile(0.03, 0.03, (0.066, -0.009, glow + 0.0007), "OF_glow", "#ff5ca8")
        m.text("Lo-fi pour", 0.0066, (0.105, -0.0025, glow + 0.0007), "OF_glow", "#ffffff", depth=0.0003)
        m.text("GPU en surchauffe", 0.0046, (0.1055, -0.0115, glow + 0.0007), "OF_glow", "#8f96ad", depth=0.0003)
        m.box((0.072, 0.0016, 0.0002), (0.087, -0.031, glow + 0.0007), "OF_glow", "#4a5270", r=0.0)
        m.box((0.03, 0.0016, 0.0002), (0.066, -0.031, glow + 0.0009), "OF_glow", AMBIENT, r=0.0)
        for k, color in enumerate(("#3ddc84", "#ffd23f", "#4aa8ff", "#ff5a5a")):
            m.tile(0.0165, 0.0165, (0.056 + k * 0.0207, -0.0545, glow + 0.0005), "OF_glow", color)


def _climate(m) -> None:
    """Sous l'écran : aérateurs, molettes de clim, rangée de touches, vide-poche."""
    _flat_vent(m, 0.03, 0.782, 0.3785, 0.13, 0.05, 2)
    _flat_vent(m, -0.13, 0.782, 0.3785, 0.13, 0.05, 2)
    with m.push(at=(-0.05, 0.705, 0.387), rot=(-12, 180, 0)):
        m.extrude(_rounded(0.31, 0.074, 0.012), 0.02, (0, 0, -0.006), "OF_piano", "#101116", r=0.004, seg=3)
        for k, (label, color) in enumerate((("19,5°", "#7df3ff"), ("AUTO", "#f2f4ff"), ("21°", "#ffb45c"))):
            x = -0.105 + 0.105 * k
            m.lathe([(0.0215, 0.0), (0.0215, 0.003), (0.0195, 0.004), (0.0185, 0.0195), (0.0165, 0.021), (0.0, 0.021)], (x, 0.007, 0.004), "OF_satin",
                    "#c2c6cf", seg=48, rot=(90, 0, 0), wave=lambda a, y: 1.0 + (0.022 if 0.0039 < y < 0.0196 and int(a * 48 / (2 * math.pi) + 0.5) % 2 else 0.0))
            m.cyl(0.0142, 0.001, (x, 0.007, 0.0255), "OF_piano", "#0c0e15", axis="z", bevel=0.0, seg=32)
            m.text(label, 0.0078, (x, 0.007, 0.0257), "OF_glow", color, depth=0.0003)
        for k, label in enumerate(("A/C", "DÉGIVR.", "MAX", "OFF", "SIÈGE")):
            x = -0.116 + 0.058 * k
            m.pad((0.05, 0.0125, 0.008), (x, -0.0265, 0.005), "OF_vinyl", "#40434d", n=3, square=8)
            m.text(label, 0.0058, (x, -0.0265, 0.0088), "OF_glow", "#dfe3f2", depth=0.0003)
        # Feux de détresse, entre les molettes.
        m.pad((0.026, 0.02, 0.01), (0.0525, 0.007, 0.0055), "OF_gloss", "#c22020", n=3, square=7)
        m.tube([(0.0525, 0.0128, 0.0112), (0.0459, 0.002, 0.0112), (0.0591, 0.002, 0.0112)], 0.0007, "OF_glow", "#ffffff", seg=4, closed=True)
    # Vide-poche ouvert, avec un téléphone en charge.
    m.box((0.3, 0.075, 0.07), (-0.05, 0.62, 0.43), "OF_piano", "#070709", r=0.012)
    m.pad((0.29, 0.016, 0.1), (-0.05, 0.588, 0.375), "OF_vinyl", BLACK, n=6)
    m.box((0.07, 0.008, 0.095), (-0.09, 0.603, 0.372), "OF_piano", "#15171c", r=0.004, rot=(-6, 18, 0), seg=3)
    m.tile(0.063, 0.087, (-0.09, 0.6076, 0.3718), "OF_glow", "#1b1440", rot=(-96, 18, 0))


# --- Volant, commodos, pédales ----------------------------------------------------------------


def _column(m) -> None:
    """Carter de colonne et commodos, dans l'axe du volant."""
    with m.push(at=(DRIVER, 0.77, 0.10), rot=(-62, 0, 0)):
        rows = []
        for y, w, h, up in ((-0.045, 0.05, 0.044, 0.0), (-0.05, 0.1, 0.082, 0.002), (-0.075, 0.118, 0.1, 0.006), (-0.16, 0.125, 0.112, 0.014), (-0.36, 0.13, 0.12, 0.03)):
            rows.append([(x, y, z + up) for x, z in _rounded(w, h, min(w, h) * 0.32, 3)])
        m.sheet(rows, "OF_vinyl", BLACK, closed=True, level=1, facing=(0, 1, 0))
        for side in (-1, 1):
            path = [(side * 0.045, -0.095, 0.026), (side * 0.085, -0.088, 0.034), (side * 0.13, -0.078, 0.042), (side * 0.178, -0.066, 0.05)]
            m.tube(path, 0.0066, "OF_vinyl", "#1c1d22", seg=12, smooth=5, r_end=0.0092)
            m.ball((0.02, 0.0195, 0.0195), path[-1], "OF_vinyl", "#1c1d22", seg=14)
            m.torus(0.0094, 0.0011, (side * 0.166, -0.069, 0.0478), "OF_chrome", "#c9ced6", axis="x", seg=18, ring=6)
            m.text("◁ ▷" if side > 0 else "ESSUIE", 0.0062, (side * 0.142, -0.0655, 0.0445), "OF_satin", "#e8eaf2", rot=(-90, 180, side * -14), depth=0.0003)


def _pedals(m) -> None:
    for x, w, h, z, name in ((0.27, 0.052, 0.13, 0.53, "gaz"), (0.38, 0.085, 0.062, 0.5, "frein"), (0.56, 0.075, 0.15, 0.55, "repos")):
        with m.push(at=(x, 0.36 if name != "gaz" else 0.345, z), rot=(-34, 180, 0)):
            m.box((w, h, 0.008), (0, 0, 0), "OF_metal", "#a7acb5", r=0.004, seg=3)
            rows = max(2, int(h / 0.026))
            for k in range(rows):
                m.pad((w * 0.78, 0.009, 0.006), (0, (k - (rows - 1) / 2) * h / rows, 0.005), "OF_rubber", "#0c0c0e", n=2, square=5)
        if name != "repos":
            m.tube([(x, 0.37, z + 0.01), (x, 0.44, z + 0.08), (x, 0.56, z + 0.1)], 0.008, "OF_metal", "#2a2c31", seg=8, smooth=4)


# --- Console centrale -------------------------------------------------------------------------


def _console(m) -> None:
    rows = []
    for z, w, top in ((0.52, 0.12, 0.57), (0.44, 0.118, 0.565), (0.33, 0.112, 0.535), (0.2, 0.108, 0.518), (0.0, 0.106, 0.512), (-0.18, 0.106, 0.508), (-0.44, 0.108, 0.5), (-0.52, 0.1, 0.49)):
        rows.append([(-0.03 + s * k * w, y, z) for s, k, y in ((1, 1.1, 0.2), (1, 1.08, 0.34), (1, 1.02, top - 0.035), (1, 0.97, top - 0.004), (1, 0.88, top),
                                                               (-1, 0.0, top), (-1, 0.88, top), (-1, 0.97, top - 0.004), (-1, 1.02, top - 0.035), (-1, 1.08, 0.34), (-1, 1.1, 0.2))])
    m.sheet(rows, "OF_vinyl", BLACK, facing=(0, 1, 0))
    for side in (-1, 1):
        m.stitches([(-0.03 + side * 0.1, 0.5145, z) for z in (0.24, 0.1, -0.1, -0.17)], THREAD)
        m.tube([(-0.03 + side * 0.088, 0.5185, z) for z in (0.3, 0.2, 0.0, -0.13)], 0.0018, "OF_chrome", "#c9ced6", seg=6, smooth=3)
    # Platine laquée : levier, touches de conduite, frein à main électrique.
    m.extrude(_rounded(0.166, 0.42, 0.018), 0.008, (-0.03, 0.5155, 0.085), "OF_piano", "#0e0f13", r=0.002, rot=(-90, 0, 0))
    for k, (label, color) in enumerate((("SPORT", "#ff6a4a"), ("ÉCO", "#3ddc84"), ("GARAGE", "#a693ff"))):
        m.pad((0.03, 0.009, 0.021), (-0.0855, 0.5215, 0.05 - k * 0.032), "OF_vinyl", "#24262c", n=3, square=7)
        m.text(label, 0.0052, (-0.0855, 0.5262, 0.05 - k * 0.032), "OF_glow", color, rot=(-90, 180, 0), depth=0.0003)
    m.pad((0.026, 0.013, 0.034), (0.032, 0.5225, -0.075), "OF_satin", TRIM, n=4, square=5)
    m.text("(P)", 0.0085, (0.032, 0.5293, -0.075), "OF_glow", "#ff5a4a", rot=(-90, 180, 0), depth=0.0003)
    # Porte-gobelets : deux puits cerclés, un café entamé.
    for z in (0.2, 0.285):
        m.lathe([(0.0, -0.05), (0.031, -0.05), (0.0355, 0.0), (0.0385, 0.0045), (0.0415, 0.0035), (0.042, 0.0)], (-0.072, 0.5195, z), "OF_rubber", "#0b0b0d", seg=32)
        m.torus(0.0398, 0.0016, (-0.072, 0.5238, z), "OF_chrome", "#c9ced6", axis="y", seg=36, ring=6)
    m.lathe([(0, 0), (0.026, 0), (0.0275, 0.004), (0.0352, 0.098), (0.0365, 0.1), (0.0352, 0.102), (0.0338, 0.1), (0.0325, 0.088), (0.0, 0.088)],
            (-0.072, 0.486, 0.285), "OF_cardboard", "#f1ece2", seg=32)
    m.lathe([(0.0302, 0.03), (0.0312, 0.03), (0.0345, 0.072), (0.0334, 0.072)], (-0.072, 0.486, 0.285), "OF_cardboard", "#8a5f3c", seg=32)
    m.lathe([(0.0375, 0.098), (0.038, 0.104), (0.0345, 0.107), (0.033, 0.113), (0.0305, 0.114), (0.029, 0.111), (0.0, 0.111)], (-0.072, 0.486, 0.285), "OF_satin", "#1b1c20", seg=32)
    # Prises USB et accoudoir en cuir piqué.
    for x in (0.012, 0.04):
        m.box((0.014, 0.003, 0.007), (x, 0.5205, 0.268), "OF_chrome", "#8d939d", r=0.001)
        m.box((0.011, 0.0034, 0.0042), (x, 0.5207, 0.268), "OF_piano", "#050506", r=0.0005)
    m.pad((0.19, 0.085, 0.33), (-0.03, 0.552, -0.32), "OF_nappa", SEAT, n=10, square=7, shape=lambda x, y, z: (0, 0.006 * (1 - x * x) if y > 0 else 0, 0))
    for side in (-1, 1):
        m.stitches([(-0.03 + side * 0.068, 0.5985 - 0.0018 * abs(k), -0.32 + k * 0.035) for k in range(-4, 5)], THREAD, smooth=3)


# --- Portières ------------------------------------------------------------------------------


def _door(m, side: int) -> None:
    def spot(x: float, y: float, z: float) -> tuple:
        return (side * x, y, z)

    stations = [0.95, 0.82, 0.62, 0.44, 0.3, 0.18, 0.0, -0.18, -0.34, -0.46, -0.6, -0.8, -1.0]

    def rest(z: float) -> float:
        """Accoudoir : présent au milieu de la portière, fondu aux deux bouts."""
        return max(0.0, 1.0 - (abs(z + 0.1) / 0.5) ** 4)

    rows = []
    for z in stations:
        a = rest(z)
        pocket = max(0.0, 1.0 - (abs(z - 0.05) / 0.62) ** 4)
        rows.append([spot(0.835, 0.905, z), spot(0.822, 0.922, z), spot(0.79, 0.922, z), spot(0.762, 0.908, z), spot(0.757, 0.88, z), spot(0.772, 0.85, z),
                     spot(0.778, 0.79, z), spot(0.776 - 0.012 * a, 0.735, z), spot(0.768 - 0.052 * a, 0.712, z), spot(0.764 - 0.072 * a, 0.695, z),
                     spot(0.764 - 0.07 * a, 0.668, z), spot(0.768 - 0.03 * a, 0.64, z), spot(0.776, 0.6, z), spot(0.776 - 0.01 * pocket, 0.49, z),
                     spot(0.77 - 0.045 * pocket, 0.455, z), spot(0.768 - 0.052 * pocket, 0.42, z), spot(0.768 - 0.04 * pocket, 0.3, z), spot(0.775, 0.22, z)])
    m.sheet(rows, "OF_vinyl", BLACK, facing=(-side, 0, 0), level=1)
    # Médaillon de cuir piqué, au-dessus de l'accoudoir.
    inlay = []
    for z in [0.36 - 0.88 * k / 8 for k in range(9)]:
        inlay.append([spot(0.7725, 0.858, z), spot(0.768, 0.845, z), spot(0.7655, 0.8, z), spot(0.7655, 0.76, z), spot(0.771, 0.742, z)])
    m.sheet(inlay, "OF_fabric", SEAT_CLOTH, facing=(-side, 0, 0))
    for y in (0.849, 0.753):
        m.stitches([spot(0.7655, y, 0.34 - 0.84 * k / 6) for k in range(7)], THREAD)
    m.tube([spot(0.7585, 0.8715, 0.62 - 1.2 * k / 6) for k in range(7)], 0.0024, "OF_glow", AMBIENT, seg=6)
    m.stitches([spot(0.7075, 0.7115, 0.2 - 0.6 * k / 5) for k in range(6)], THREAD)
    # Poignée d'ouverture : palette chromée dans sa cuvette.
    with m.push(at=spot(0.7665, 0.802, 0.265), rot=(0, -90 * side, 0)):
        m.extrude(_rounded(0.13, 0.046, 0.02), 0.012, (0, 0, -0.0035), "OF_piano", "#0b0c0f", r=0.004, seg=3)
        m.tube([(x, y, 0.0035) for x, y in _rounded(0.132, 0.048, 0.021, 5)], 0.0016, "OF_chrome", "#c9ced6", seg=6, closed=True)
        m.pad((0.098, 0.017, 0.013), (0.006 * side, 0.002, 0.011), "OF_chrome", "#d5dae2", n=5, square=4)
    # Commandes de vitres sur l'accoudoir, poignée de tirage.
    with m.push(at=spot(0.733, 0.7155, 0.115), rot=(6, 0, -9 * side)):
        m.extrude(_rounded(0.05, 0.15, 0.012), 0.008, (0, 0, 0), "OF_piano", "#0e0f13", r=0.002, rot=(-90, 0, 0))
        for k in range(4 if side > 0 else 1):
            m.pad((0.017, 0.011, 0.026), ((k % 2 - 0.5) * 0.022 if side > 0 else 0.0, 0.0065, 0.036 - (k // 2) * 0.036), "OF_vinyl", "#3a3d45", n=3, square=4, rot=(-14, 0, 0))
        m.pad((0.02, 0.009, 0.02), (0.0, 0.006, -0.045), "OF_satin", TRIM, n=3, square=3)
    m.tube([spot(0.716, 0.69, -0.13), spot(0.688, 0.708, -0.16), spot(0.686, 0.712, -0.24), spot(0.688, 0.708, -0.32), spot(0.716, 0.69, -0.35)], 0.0125,
           "OF_nappa", SEAT, seg=14, smooth=6)
    # Haut-parleur : grille percée, cerclée.
    with m.push(at=spot(0.7665, 0.545, 0.5), rot=(0, -90 * side, 0)):
        m.lathe([(0.0, 0.0015), (0.07, 0.0), (0.078, 0.0045), (0.083, 0.003), (0.086, -0.006)], (0, 0, 0), "OF_vinyl", "#1a1b20", seg=44, rot=(90, 0, 0))
        m.torus(0.0815, 0.0016, (0, 0, 0.0036), "OF_chrome", "#aeb4be", axis="z", seg=44, ring=6)
        for ring in range(1, 6):
            for k in range(ring * 6):
                a = 2 * math.pi * k / (ring * 6)
                m.cyl(0.0033, 0.0012, (0.0132 * ring * math.cos(a), 0.0132 * ring * math.sin(a), 0.0022), "OF_piano", "#020203", axis="z", bevel=0.0, seg=6)
    # Joint de vitre, peau extérieure et rétroviseur.
    m.tube([spot(0.838, 0.918, 0.93), spot(0.84, 0.921, 0.3), spot(0.838, 0.921, -0.4), spot(0.835, 0.92, -1.0)], 0.009, "OF_rubber", "#0c0c0e", seg=8, smooth=3)
    outer = [[spot(0.852, 0.915, z), spot(0.872, 0.89, z), spot(0.886, 0.78, z), spot(0.89, 0.6, z), spot(0.875, 0.35, z)] for z in (0.95, 0.4, -0.2, -0.8, -1.2)]
    m.sheet(outer, "Paint_gloss", "#f2f2f2", facing=(side, 0, 0), level=1)
    m.extrude([(0.0, 0.0), (0.18, 0.0), (0.0, 0.135)] if side > 0 else [(0.0, 0.0), (0.0, 0.135), (-0.18, 0.0)], 0.018, spot(0.812, 0.922, 0.9), "OF_vinyl", BLACK, r=0.004,
              rot=(0, 90 * side, 0) if side > 0 else (0, -90 * side - 180 + 180, 0))
    m.tube([spot(0.845, 0.955, 0.75), spot(0.89, 0.962, 0.735), spot(0.93, 0.975, 0.725)], 0.017, "OF_vinyl", "#17181c", seg=12, smooth=4)
    with m.push(at=spot(0.985, 0.995, 0.71), rot=(0, 12 * side, 0)):
        m.pad((0.2, 0.135, 0.115), (0, 0, 0), "Paint_gloss", "#f2f2f2", n=8, square=3.6,
              shape=lambda x, y, z: (0, 0, 0.032 * z * (1 - 0.3 * (x * x + y * y)) if z > 0 else 0))
        m.extrude(_rounded(0.178, 0.112, 0.035, 6), 0.01, (0, 0, -0.054), "OF_piano", "#0a0a0c", r=0.003)
        m.extrude(_rounded(0.166, 0.1, 0.03, 6), 0.003, (0, 0, -0.0595), "OF_chrome", "#dfe6ee", r=0.0008)
        m.box((0.05, 0.007, 0.004), (0.06 * side, 0.03, 0.062), "OF_glow", "#a85a12", r=0.001)


# --- Montants, pavillon, pare-brise ----------------------------------------------------------


def _frame(m) -> None:
    for side in (-1, 1):
        # Montant avant : garniture claire, fine et galbée.
        path = smooth_path([(0.79, 0.915, 0.93), (0.735, 1.06, 0.735), (0.668, 1.2, 0.48), (0.612, 1.285, 0.27)], 4)
        rows = []
        for k, p in enumerate(path):
            wide = 0.043 - 0.008 * k / len(path)
            rows.append([(side * (p.x + u * wide * 0.55 + 0.012), p.y + v * 0.02 + u * 0.004, p.z + u * -wide * 0.75 + v * 0.012)
                         for u, v in ((1, 0), (0.7, 0.75), (0, 1), (-0.75, 0.7), (-1, 0), (-0.75, -0.75), (0, -1), (0.7, -0.75))])
        m.sheet(rows, "OF_cloth", LINER, closed=True, level=1, facing=(-side, 0, 0))
        m.tube([(side * (p.x + 0.036), p.y + 0.012, p.z + 0.028) for p in path], 0.011, "OF_rubber", "#0b0b0d", seg=8)
        # Montant central, avec le renvoi de ceinture.
        rows = [[(side * (x + dx), y, -0.47 + dz * w) for dx, dz in ((0.03, 1), (0.0, 0.8), (-0.012, 0), (0.0, -0.8), (0.03, -1))]
                for x, y, w in ((0.79, 0.9, 0.085), (0.745, 1.0, 0.07), (0.68, 1.15, 0.062), (0.612, 1.275, 0.075))]
        m.sheet(rows, "OF_cloth", LINER, facing=(-side, 0, 0))
        with m.push(at=(side * 0.7, 1.09, -0.47), rot=(0, -90 * side, 24 * 0)):
            m.pad((0.034, 0.075, 0.02), (0, 0, 0.01), "OF_vinyl", BLACK, n=4, square=5)
            m.box((0.05, 0.012, 0.008), (0, -0.012, 0.024), "OF_chrome", "#aeb4be", r=0.003)
        m.box((0.004, 0.62, 0.046), (side * 0.728, 0.77, -0.44), "OF_fabric", "#1a1b20", r=0.0015, rot=(0, 0, side * 7))
        # Montant arrière et custode.
        rows = [[(side * (x + dx), y, z + dz) for dx, dz in ((0.05, 0.14), (0.0, 0.1), (-0.02, 0.0), (-0.05, -0.12), (-0.03, -0.24))]
                for x, y, z in ((0.79, 0.88, -1.5), (0.74, 1.0, -1.42), (0.67, 1.16, -1.3), (0.6, 1.27, -1.16))]
        m.sheet(rows, "OF_cloth", LINER, facing=(-side, 0, 0.4))
        # Poignée de maintien.
        m.tube([(side * 0.585, 1.262, -0.02), (side * 0.562, 1.236, -0.045), (side * 0.557, 1.228, -0.12), (side * 0.562, 1.236, -0.195), (side * 0.585, 1.262, -0.22)],
               0.0105, "OF_vinyl", "#8d8a82", seg=12, smooth=6)
        for z in (-0.02, -0.22):
            m.pad((0.026, 0.02, 0.034), (side * 0.588, 1.267, z), "OF_vinyl", "#8d8a82", n=3, square=4)
    # Ciel de toit : tendu, un peu bombé, qui redescend vers les portes et le pare-brise.
    rows = []
    for z, high in ((0.285, 1.29), (0.255, 1.284), (0.2, 1.302), (0.05, 1.312), (-0.3, 1.318), (-0.7, 1.316), (-1.05, 1.3), (-1.2, 1.27)):
        half = 0.615 if z > -1.0 else 0.6
        rows.append([(x * half, high - 0.036 * abs(x) ** 5, z) for x in (-1, -0.92, -0.7, -0.35, 0, 0.35, 0.7, 0.92, 1)])
    m.sheet(rows, "OF_cloth", LINER, facing=(0, -1, 0), level=1)
    m.sheet([[(x * 0.66, 1.352 - 0.05 * abs(x) ** 3, z) for x in (-1, -0.8, 0, 0.8, 1)] for z in (0.31, 0.2, -0.4, -1.0, -1.3)], "Paint_gloss", "#f2f2f2", facing=(0, 1, 0), level=1)
    for side in (-1, 1):
        m.sheet([[(side * 0.66, 1.302, z), (side * 0.664, 1.285, z), (side * 0.64, 1.262, z), (side * 0.605, 1.262, z)] for z in (0.31, -0.2, -0.8, -1.3)],
                "OF_rubber", "#0c0c0e", facing=(side, -1, 0), level=1)
    # Pare-soleil, plafonnier, attache du rétroviseur.
    for x in (-0.335, 0.335):
        m.pad((0.43, 0.02, 0.165), (x, 1.2815, 0.165), "OF_cloth", shade(LINER, 0.93), rot=(-5, 0, 0), n=8, square=7)
        m.stitches([(x - 0.195 + 0.39 * k / 5, 1.2745, 0.097) for k in range(6)], "#8d897f")
        m.tube([(x + math.copysign(0.2, x), 1.29, 0.232), (x - math.copysign(0.21, x), 1.29, 0.236)], 0.0042, "OF_vinyl", "#6f6c66", seg=8)
    m.text("NE PAS LIRE EN CONDUISANT", 0.0105, (0.335, 1.2708, 0.17), "OF_satin", "#5b4a12", rot=(85, 180, 0), depth=0.0003)
    m.pad((0.17, 0.036, 0.13), (0, 1.289, 0.13), "OF_vinyl", "#8d8a82", n=6, square=6)
    for x in (-0.04, 0.04):
        m.pad((0.055, 0.008, 0.06), (x, 1.2705, 0.13), "OF_satin", "#f3efe2", n=4, square=5)
    m.tube([(0, 1.285, 0.262), (0, 1.262, 0.275), (0, 1.243, 0.272)], 0.0085, "OF_vinyl", "#17181c", seg=10, smooth=4)
    m.pad((0.256, 0.078, 0.034), (0, 1.235, 0.265), "OF_piano", "#101114", n=10, square=5, shape=lambda x, y, z: (0, 0, 0.012 * (abs(x) ** 2) * (1 if z > 0 else 0)))
    m.extrude(_rounded(0.238, 0.062, 0.02, 6), 0.004, (0, 1.235, 0.2486), "OF_chrome", "#c9d3dc", r=0.0008)
    # Pare-brise : joint noir, bandeau teinté, vignettes.
    glass = [(-0.8, 0.915, 0.965), (-0.4, 0.92, 1.0), (0, 0.922, 1.01), (0.4, 0.92, 1.0), (0.8, 0.915, 0.965)]
    top = [(-0.63, 1.288, 0.295), (-0.3, 1.296, 0.315), (0, 1.298, 0.32), (0.3, 1.296, 0.315), (0.63, 1.288, 0.295)]
    m.tube(glass, 0.013, "OF_rubber", "#0b0b0d", seg=8, smooth=5)
    m.tube(top, 0.013, "OF_rubber", "#0b0b0d", seg=8, smooth=5)
    m.sheet([[tuple(a + (b - a) * t for a, b in zip(p, q)) for p, q in zip(top, glass)] for t in (0.02, 0.13)], "OF_glass_blue", "#1b2c52", facing=(0, 0, -1), level=1)
    m.cyl(0.026, 0.0012, (-0.655, 1.02, 0.84), "OF_satin", "#3ddc84", bevel=0.0, seg=28, rot=(52, 0, 0))
    m.text("Crit'IA\n0", 0.012, (-0.655, 1.0194, 0.8385), "OF_satin", "#0d3a20", rot=(-38, 180, 0), depth=0.0003)
    for x, lean in ((0.52, 5), (-0.18, 5)):
        m.tube([(x, 0.925, 1.04), (x - 0.3, 0.936, 1.03), (x - 0.56, 0.941, 1.018)], 0.0055, "OF_rubber", "#08080a", seg=6, smooth=3)


def _hood(m) -> None:
    """Capot nervuré et grille d'auvent : ce qu'on voit de la voiture devant soi."""
    m.sheet([[(x, 0.9 - 0.03 * abs(x), z) for x in (-0.8, -0.4, 0, 0.4, 0.8)] for z in (0.96, 1.1)], "OF_vinyl", "#0f1013", facing=(0, 1, 0), level=1)
    rows = []
    for v in (0.0, 0.06, 0.25, 0.5, 0.75, 0.92, 1.0):
        z = 1.07 + 0.78 * v
        wide = 0.79 - 0.13 * v ** 2.6
        row = []
        for u in (-1, -0.93, -0.72, -0.6, -0.56, -0.3, 0, 0.3, 0.56, 0.6, 0.72, 0.93, 1):
            rib = 0.016 if abs(u) in (0.6, 0.56) else 0.013 if abs(u) < 0.5 else 0.0
            row.append((u * wide, 0.915 + rib - 0.045 * abs(u) ** 3.5 - 0.3 * v ** 2.4 - (0.03 if abs(u) == 1 else 0), z))
        rows.append(row)
    m.sheet(rows, "Paint_gloss", "#f2f2f2", facing=(0, 1, 0))


# --- Sièges, sol, arrière ----------------------------------------------------------------------


def _quilt(depth: float, lines: int):
    """Matelassage : sillons en travers du coussin."""
    def shape(x: float, y: float, z: float) -> tuple:
        if y < 0.2:
            return (0, 0, 0)
        phase = (z * 0.5 + 0.5) * lines
        return (0, -depth * math.exp(-((phase - round(phase)) / 0.09) ** 2) + 0.012 * (1 - x * x), 0)
    return shape


def _seat(m, x: float) -> None:
    # Assise : coussin matelassé entre deux boudins, coque dessous.
    m.pad((0.33, 0.15, 0.5), (x, 0.42, -0.35), "OF_fabric", SEAT_CLOTH, n=12, square=8, shape=_quilt(0.012, 5))
    for side in (-1, 1):
        m.pad((0.115, 0.185, 0.5), (x + side * 0.205, 0.425, -0.36), "OF_nappa", SEAT, n=7, square=3.6, rot=(0, 0, side * 8))
        m.stitches([(x + side * 0.158, 0.4985 - 0.004 * abs(k), -0.35 + k * 0.045) for k in range(-4, 5)], THREAD)
    m.pad((0.46, 0.13, 0.12), (x, 0.418, -0.12), "OF_nappa", SEAT, n=8, square=4)
    m.box((0.44, 0.13, 0.42), (x, 0.295, -0.37), "OF_vinyl", BLACK, r=0.03, seg=3)
    # Dossier galbé et appui-tête.
    with m.push(at=(x, 0.79, -0.64), rot=(-14, 0, 0)):
        m.pad((0.3, 0.13, 0.58), (0, 0, 0), "OF_fabric", SEAT_CLOTH, n=12, square=8, rot=(90, 0, 0), shape=_quilt(0.012, 6))
        for side in (-1, 1):
            m.pad((0.12, 0.19, 0.56), (side * 0.19, -0.01, 0.022), "OF_nappa", SEAT, n=7, square=3.4, rot=(90, 0, side * -10))
            m.cyl(0.0065, 0.14, (side * 0.055, 0.35, 0.0), "OF_chrome", "#c9ced6", seg=12)
            m.stitches([(side * 0.142, 0.045 * k, 0.0665 - 0.002 * abs(k)) for k in range(-5, 6)], THREAD)
        m.pad((0.4, 0.12, 0.11), (0, 0.27, -0.005), "OF_nappa", SEAT, n=8, square=4)
        m.pad((0.27, 0.17, 0.105), (0, 0.455, 0.012), "OF_nappa", SEAT, n=9, square=4, shape=lambda px, py, pz: (0, 0, 0.012 * (1 - px * px) if pz > 0 else 0))
        m.box((0.42, 0.54, 0.03), (0, -0.01, -0.075), "OF_vinyl", BLACK, r=0.014, seg=3)


def _floor(m) -> None:
    m.sheet([[(x, 0.225 + (0.06 if abs(x) > 0.7 else 0.0), z) for x in (-0.79, -0.72, -0.4, 0, 0.4, 0.72, 0.79)] for z in (0.56, 0.3, 0.0, -0.4, -0.9, -1.0)],
            "OF_fabric", "#26272c", facing=(0, 1, 0))
    m.sheet([[(x, y, z) for x in (-0.79, -0.4, 0, 0.4, 0.79)] for y, z in ((0.22, 0.54), (0.3, 0.6), (0.42, 0.68), (0.56, 0.72))], "OF_fabric", "#202126", facing=(0, 0.4, -1))
    for x in (0.42, -0.45):
        with m.push(at=(x, 0.243, 0.22), rot=(0, 0, 0)):
            m.pad((0.46, 0.018, 0.6), (0, 0, 0), "OF_fabric", "#303239", n=5, square=14)
            m.tube([(px, 0.004, py) for px, py in _rounded(0.455, 0.595, 0.03, 3)], 0.006, "OF_nappa", "#4a3d78", seg=6, closed=True)
            m.text("OVERFIT", 0.036, (0.0, 0.0098, -0.22), "OF_fabric", "#8f7ae8", rot=(-90, 180, 0), depth=0.0006)
    m.pad((0.2, 0.012, 0.16), (0.36, 0.256, 0.36), "OF_rubber", "#141518", n=4, square=9)


def _rear(m) -> None:
    m.pad((1.28, 0.2, 0.52), (0, 0.42, -1.16), "OF_nappa", SEAT, n=8, square=6, shape=lambda x, y, z: (0, -0.03 * math.exp(-(abs(abs(x) - 0.45) / 0.35) ** 2) if y > 0 else 0, 0))
    for x in (-0.36, 0.36):
        with m.push(at=(x, 0.78, -1.44), rot=(-16, 0, 0)):
            m.pad((0.6, 0.6, 0.17), (0, 0, 0), "OF_nappa", SEAT, n=6, square=6)
            m.pad((0.3, 0.13, 0.54), (0, 0.0, 0.03), "OF_fabric", SEAT_CLOTH, n=8, square=8, rot=(90, 0, 0), shape=_quilt(0.01, 5))
            m.pad((0.25, 0.13, 0.1), (0, 0.375, -0.01), "OF_nappa", SEAT, n=6, square=4)
    m.pad((1.4, 0.04, 0.42), (0, 0.985, -1.68), "OF_fabric", "#2a2b31", n=6, square=12)
    m.box((1.6, 0.5, 0.03), (0, 0.72, -1.86), "OF_vinyl", BLACK, r=0.01)
    m.tube([(-0.62, 1.0, -1.87), (-0.52, 1.24, -1.35), (0, 1.265, -1.32), (0.52, 1.24, -1.35), (0.62, 1.0, -1.87)], 0.016, "OF_rubber", "#0b0b0d", seg=8)


def _trinkets(m) -> None:
    """Souvenirs de la boîte : dé en feutrine, pense-bête, badge."""
    m.tube([(0.03, 1.205, 0.255), (0.034, 1.16, 0.256), (0.036, 1.11, 0.255)], 0.0012, "OF_fabric", "#e8e4ff", seg=5, smooth=3)
    for at, spin in (((0.037, 1.09, 0.255), (12, 24, 8)), ((0.012, 1.066, 0.25), (-8, 40, -14))):
        with m.push(at=at, rot=spin):
            m.pad((0.036, 0.036, 0.036), (0, 0, 0), "OF_cloth", "#e64c97", n=3, square=9)
            for face in ((0, 180), (0, 90), (90, 0)):
                with m.push(rot=(face[0], face[1], 0)):
                    for px, py in ((-0.009, 0.009), (0.009, -0.009), (0, 0), (0.009, 0.009), (-0.009, -0.009), (0.009, 0)):
                        m.cyl(0.0027, 0.0016, (px, py, 0.0179), "OF_cloth", "#ffffff", axis="z", bevel=0.0, seg=8)
    m.tube([(0.03, 1.165, 0.2558), (0.02, 1.12, 0.252), (0.013, 1.084, 0.25)], 0.0012, "OF_fabric", "#e8e4ff", seg=5, smooth=3)
    m.box((0.07, 0.0012, 0.07), (-0.3, 0.9335, 0.5), "OF_cardboard", "#ffe66b", r=0.0, rot=(-2, 14, 0))
    m.text("NE PAS FAIRE\nCONFIANCE\nAU GPS", 0.0098, (-0.3, 0.9345, 0.5), "OF_matte", "#2a2410", rot=(-92, 194, 0), depth=0.0003)


@model("vr")
def cockpit(m) -> None:
    """Tout l'habitacle fixe ; le volant, le levier et les aiguilles sont à part."""
    m.grounded = False
    m.shade_reach, m.shade_force, m.shade_rays = 0.7, 0.66, 40
    _dash(m)
    _cluster(m)
    _screen(m)
    _climate(m)
    _column(m)
    _pedals(m)
    _console(m)
    for side in (-1, 1):
        _door(m, side)
    _frame(m)
    _hood(m)
    _seat(m, DRIVER)
    _seat(m, -0.42)
    _floor(m)
    _rear(m)
    _trinkets(m)


@model("vr")
def steering_wheel(m) -> None:
    """Volant posé à plat : +y vers le conducteur, haut du volant vers +z."""
    m.grounded = False
    m.shade_reach, m.shade_force, m.shade_rays = 0.12, 0.8, 32
    # Jante gainée : section ovale, épaissie à dix heures dix, cuir lisse et cuir perforé.
    count, ring = 96, 14
    for part in range(4):
        # Quatre arcs, pour alterner les deux cuirs.
        rows = []
        start, stop = ((50, 130), (130, 230), (230, 310), (310, 410))[part]
        steps = max(8, int(count * (stop - start) / 360))
        for k in range(steps + 1):
            a = math.radians(start + (stop - start) * k / steps)
            grip = sum(math.exp(-(((math.degrees(a) - c + 180) % 360 - 180) / 13.0) ** 2) for c in (58, 302))
            seam = 0.0009 if k in (0, steps) else 0.0
            rows.append([((0.17 + math.cos(b) * (0.0165 + 0.0014 * grip - seam)) * math.sin(a), math.sin(b) * (0.0162 + 0.0016 * grip - seam),
                          (0.17 + math.cos(b) * (0.0165 + 0.0014 * grip - seam)) * math.cos(a)) for b in (2 * math.pi * j / ring for j in range(ring))])
        m.sheet(rows, "OF_nappa", "#3b3e47" if part % 2 == 0 else "#2c2e35", closed=True, level=1, facing=(0, 0, 0))
    for a in (50, 130, 230, 310):
        t = math.radians(a)
        m.torus(0.0168, 0.0011, (0.17 * math.sin(t), 0, 0.17 * math.cos(t)), "OF_piano", "#0b0b0d", rot=(0, a, 90), seg=20, ring=6)
    # Couture en croisillons au creux de la jante.
    for k in range(132):
        a = 2 * math.pi * k / 132
        r0, r1 = 0.1538, 0.1548
        lean = 0.016 if k % 2 else -0.016
        m.tube([(r0 * math.sin(a - lean), -0.0045, r0 * math.cos(a - lean)), (r1 * math.sin(a + lean) * 0.996, 0.0045, r1 * math.cos(a + lean) * 0.996)], 0.0007, "OF_fabric", THREAD, seg=4)
    # Branches : deux côtés larges, une double en bas, insert satiné.
    for a in (90, 270):
        with m.push(rot=(0, a, 0)):
            rows = [[(x * w, y, z) for x, y in ((-1, -0.008), (-0.92, 0.0015), (-0.5, 0.0045), (0.5, 0.0045), (0.92, 0.0015), (1, -0.008))]
                    for z, w in ((0.045, 0.034), (0.08, 0.027), (0.12, 0.021), (0.148, 0.022), (0.158, 0.026))]
            m.sheet(rows, "OF_satin", TRIM, facing=(0, 1, 0), thick=0.004)
            m.extrude(_rounded(0.036, 0.05, 0.009), 0.006, (0, 0.0045, 0.098), "OF_piano", "#0c0d11", r=0.002, rot=(-90, 0, 0))
            for i, (dx, dz) in enumerate(((0, 0.0155), (0, -0.0155), (0.0095, 0), (-0.0095, 0))):
                m.pad((0.0125, 0.005, 0.0125), (dx, 0.0085, 0.098 + dz), "OF_vinyl", "#2c2e35", n=2, square=4)
                m.text(("+", "−", "»", "«")[i], 0.0088, (dx, 0.0112, 0.098 + dz), "OF_glow", "#dfe3f2", rot=(-90, 180 - a, 0), depth=0.0002)
            m.lathe([(0, 0.0125), (0.0035, 0.0125), (0.0042, 0.0115), (0.0042, 0.006), (0, 0.006)], (0, 0, 0.098), "OF_chrome", "#aeb4be", seg=16)
    for side in (-1, 1):
        rows = [[(side * x + dx * 0.0085, y, z) for dx, y in ((-1, -0.008), (-0.8, 0.001), (0, 0.0025), (0.8, 0.001), (1, -0.008))]
                for x, z in ((0.017, -0.045), (0.02, -0.09), (0.025, -0.13), (0.031, -0.156))]
        m.sheet(rows, "OF_satin", TRIM, facing=(0, 1, 0), thick=0.004)
    # Coussin d'airbag : trapèze de cuir bombé, couture et emblème.
    rows = []
    for t in (0.0, 0.05, 0.25, 0.5, 0.75, 0.95, 1.0):
        z = -0.058 + 0.112 * t
        half = 0.046 + 0.026 * math.sin(math.pi * min(1.0, t * 0.9 + 0.05)) + 0.006 * t
        lift = 0.018 * math.sin(math.pi * (0.08 + 0.84 * t)) ** 0.6
        rows.append([(x * half, (0.008 + lift) * (1 - abs(x) ** 6) - 0.008 * abs(x) ** 6, z) for x in (-1, -0.94, -0.6, 0, 0.6, 0.94, 1)])
    m.sheet(rows, "OF_nappa", "#383b44", facing=(0, 1, 0))
    m.lathe([(0, -0.028), (0.055, -0.026), (0.06, -0.01), (0.054, 0.002), (0.0, 0.004)], mat="OF_vinyl", color="#141519", seg=32)
    m.lathe([(0.0, 0.0278), (0.0195, 0.0272), (0.0215, 0.026), (0.0222, 0.022)], mat="OF_piano", color="#17131f", seg=40)
    m.torus(0.021, 0.0016, (0, 0.0268, 0), "OF_chrome", "#e3e7ee", axis="y", seg=44, ring=8)
    m.text("OVERFIT", 0.0082, (0, 0.0278, 0.0), "OF_chrome", "#f2f4f8", rot=(-90, 180, 0), depth=0.0006)
    m.cyl(0.022, 0.1, (0, -0.07, 0), "OF_vinyl", "#101114", seg=20)


@model("vr")
def drive_lever(m) -> None:
    """Levier de marche : pousser pour avancer, tirer pour reculer."""
    m.grounded = False
    m.shade_reach, m.shade_force = 0.08, 0.75
    m.lathe([(0.05, -0.044), (0.047, -0.036), (0.043, -0.026), (0.0385, -0.017), (0.0345, -0.006), (0.029, 0.005), (0.0245, 0.017), (0.0185, 0.03), (0.0135, 0.044), (0.012, 0.052)],
            mat="OF_nappa", color=SEAT, seg=40, wave=lambda a, y: 1.0 + 0.07 * math.sin(a * 4 + y * 70) * max(0.0, min(1.0, (0.045 - y) / 0.05)))
    m.torus(0.049, 0.0032, (0, -0.043, 0), "OF_chrome", "#c9ced6", axis="y", seg=40, ring=8)
    m.lathe([(0.0125, 0.05), (0.0145, 0.052), (0.0145, 0.06), (0.0115, 0.064), (0.0095, 0.07), (0.0088, 0.15)], mat="OF_chrome", color="#c9ced6", seg=24)
    # Pommeau : cuir en bas, coiffe satinée gravée de la grille.
    rows = []
    for y, w, d, back in ((0.138, 0.011, 0.011, 0.0), (0.15, 0.017, 0.019, 0.001), (0.17, 0.0215, 0.027, 0.003), (0.188, 0.0235, 0.03, 0.005), (0.2, 0.0225, 0.0285, 0.006), (0.206, 0.017, 0.022, 0.006), (0.2075, 0.008, 0.011, 0.006)):
        rows.append([(w * math.cos(a), y, d * math.sin(a) - back) for a in (2 * math.pi * k / 12 for k in range(12))])
    m.sheet(rows, "OF_nappa", "#2b2d33", closed=True, facing=(0, 0, 0))
    m.pad((0.034, 0.006, 0.043), (0, 0.2065, -0.006), "OF_satin", TRIM, n=6, square=3)
    for letter, z in (("D", 0.0075), ("N", -0.006), ("R", -0.0195)):
        m.text(letter, 0.0092, (0, 0.2098, z), "OF_glow", "#ffffff", rot=(-90, 180, 0), depth=0.0003)
