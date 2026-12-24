"""Composants d'ordinateur, à l'échelle réelle. Chaque pièce est dessinée dans
son repère de montage : les mêmes fonctions servent au modèle isolé (atelier)
et au PC complet (garage).

Repère des pièces : +y sort de la carte mère (sens où l'on enfiche), z est la
longueur de la carte, x sa largeur."""

from __future__ import annotations

import math

from kit import shade

BLACK = "#17181a"
DARK = "#24262a"
STEEL = "#aeb3b9"
GOLD = "#c9a050"
PCB = "#12161b"


def contacts(m, length: float, at, count: int = 24, axis: str = "z", height: float = 0.004) -> None:
    for k in range(count):
        p = length * ((k + 0.5) / count - 0.5)
        offset = (0, 0, p) if axis == "z" else (p, 0, 0)
        size = (0.0019, height, length / count * 0.62) if axis == "z" else (length / count * 0.62, height, 0.0019)
        m.box(size, (at[0] + offset[0], at[1], at[2] + offset[2]), "OF_brass", GOLD, r=0.0)


def fan(m, size: float, at=(0, 0, 0), rot=(0, 0, 0), color: str = BLACK, blades: int = 9, glow: bool = False, thick: float = 0.025) -> None:
    """Ventilateur d'axe y : cadre, pales vrillées, moyeu, silentblocs."""
    with m.push(at, rot):
        h = size / 2
        r = h * 0.94
        m.torus(r + 0.001, 0.0022, (0, thick / 2 - 0.002, 0), "OF_satin", color, seg=32, ring=6)
        m.torus(r + 0.001, 0.0022, (0, -thick / 2 + 0.002, 0), "OF_satin", color, seg=32, ring=6)
        m.cyl(r + 0.0015, thick, (0, 0, 0), "OF_satin", color, bevel=0, seg=32, caps=False)
        m.cyl(r, thick * 0.98, (0, 0, 0), "OF_satin", shade(color, 0.8), bevel=0, seg=32, caps=False)
        for sx in (-1, 1):
            for sz in (-1, 1):
                c = h - size * 0.07
                m.box((size * 0.14, thick, size * 0.14), (sx * c, 0, sz * c), "OF_satin", color, r=size * 0.02, seg=2)
                m.cyl(size * 0.022, 0.0012, (sx * c, thick / 2, sz * c), "OF_matte", "#050506", seg=10, bevel=0)
            m.box((size * 0.02, thick, size * 0.74), (sx * (h - size * 0.01), 0, 0), "OF_satin", color, r=0.0)
            m.box((size * 0.74, thick, size * 0.02), (0, 0, sx * (h - size * 0.01)), "OF_satin", color, r=0.0)
        blade_mat, blade = ("OF_glass_dark", "#c9d2da") if glow else ("OF_satin", shade(color, 1.5))
        for k in range(blades):
            with m.push(rot=(0, 360 * k / blades, 0)):
                rows = []
                for t in (0.0, 0.33, 0.66, 1.0):
                    x = size * 0.16 + (r * 0.96 - size * 0.16) * t
                    w = size * (0.075 + 0.05 * t)
                    lean = math.radians(42 - 16 * t)
                    z0 = size * 0.05 * t * t
                    dy, dz = w * math.sin(lean), w * math.cos(lean)
                    rows.append([(x, -dy, z0 - dz), (x, dy, z0 + dz), (x, dy - 0.0012, z0 + dz), (x, -dy - 0.0012, z0 - dz)])
                m.loft(rows, mat=blade_mat, color=blade, sharp=60)
        m.cyl(size * 0.17, thick * 0.84, (0, 0, 0), "OF_satin", color, seg=24, bevel=0.002)
        m.cyl(size * 0.1, 0.0006, (0, thick * 0.42, 0), "OF_metal", STEEL, seg=20, bevel=0)
        if glow:
            m.torus(r - 0.003, 0.0018, (0, thick / 2 - 0.001, 0), "OF_glow", "#59d8ff", seg=32, ring=6)
        for a in (0.5, 2.6, 4.7):
            m.box((r * 0.84, 0.003, 0.005), (r * 0.55 * math.cos(a), -thick * 0.45, r * 0.55 * math.sin(a)), "OF_satin", color, rot=(0, -math.degrees(a), 0), r=0.0)


def motherboard(m, server: bool = False) -> None:
    """Carte ATX : 0,244 (x) × 0,305 (z), E/S vers −x… pièces vers +y."""
    w, d = (0.305, 0.4) if server else (0.244, 0.305)
    m.box((w, 0.0016, d), (0, 0.0008, 0), "OF_gloss", "#12301f" if server else PCB, r=0.0)
    y = 0.0016
    for sx in (-1, 0, 1):
        for sz in (-1, 0, 1):
            m.cyl(0.004, 0.0004, (sx * (w / 2 - 0.008), y + 0.0002, sz * (d / 2 - 0.008)), "OF_brass", GOLD, seg=14, bevel=0)
    # Pistes : fines lignes cuivrées à peine visibles.
    for k in range(26):
        z = -d / 2 + 0.02 + (d - 0.04) * m.random.random()
        x = m.random.uniform(-w / 2 + 0.03, w / 2 - 0.03)
        length = m.random.uniform(0.015, 0.06)
        flat = m.random.random() < 0.5
        m.tile(length if flat else 0.0006, 0.0006 if flat else length, (x, y + 0.0002, z), "OF_satin", "#1f5a3a" if server else "#26313a", rot=(-90, 0, 0))
    sockets = ((-0.055, -0.11), (0.055, -0.11)) if server else ((-0.03, -0.075),)
    for sx, sz in sockets:
        m.box((0.056, 0.0045, 0.056), (sx, y + 0.0022, sz), "OF_satin", "#1d1f22", r=0.001)
        m.box((0.048, 0.001, 0.048), (sx, y + 0.0047, sz), "OF_metal", STEEL, r=0.0)
        m.box((0.04, 0.0012, 0.04), (sx, y + 0.005, sz), "OF_brass", "#a88a48", r=0.0)
        m.tube([(sx + 0.031, y + 0.004, sz + 0.03), (sx + 0.031, y + 0.004, sz - 0.028), (sx + 0.022, y + 0.004, sz - 0.032)], 0.0009, "OF_metal", STEEL, seg=6)
    # Emplacements RAM (à droite du processeur), PCIe, M.2.
    slots = [0.052, 0.062, 0.072, 0.082] if not server else [-0.135, -0.125, -0.115, 0.115, 0.125, 0.135]
    ram_z = -0.11 if server else -0.07
    for k, x in enumerate(slots):
        m.box((0.0065, 0.0085, 0.139), (x, y + 0.0042, ram_z), "OF_satin", "#0e0f10" if k % 2 else "#34373c", r=0.0008, seg=1)
        for s in (-1, 1):
            m.box((0.0058, 0.012, 0.006), (x, y + 0.006, ram_z + s * 0.0725), "OF_satin", "#c9ccd0", r=0.001, seg=1)
    if server:
        for k in range(8):
            m.box((0.0075, 0.011, 0.089), (-0.133 + 0.038 * k, y + 0.0055, 0.125), "OF_satin", "#17181a", r=0.0008, seg=1)
    else:
        for k, z in enumerate((0.035, 0.095)):
            m.box((0.089, 0.011, 0.0075), (-0.045, y + 0.0055, z), "OF_metal" if k == 0 else "OF_satin", "#8f959c" if k == 0 else "#17181a", r=0.0008, seg=1)
        m.box((0.025, 0.011, 0.0075), (-0.077, y + 0.0055, 0.125), "OF_satin", "#17181a", r=0.0008, seg=1)
        m.box((0.022, 0.004, 0.006), (-0.02, y + 0.002, 0.012), "OF_satin", "#0e0f10", r=0.0, rot=(0, 90, 0))
        # Dissipateurs, E/S, chipset.
        m.box((0.026, 0.028, 0.1), (-0.094, y + 0.014, -0.085), "OF_metal", "#33373d", r=0.004)
        for k in range(7):
            m.box((0.0268, 0.0288, 0.0022), (-0.094, y + 0.0142, -0.127 + 0.014 * k), "OF_metal", "#1d2024", r=0.0)
        m.box((0.075, 0.024, 0.022), (-0.03, y + 0.012, -0.133), "OF_metal", "#33373d", r=0.004)
        m.box((0.056, 0.009, 0.056), (0.066, y + 0.0045, 0.082), "OF_metal", "#2c3036", r=0.004)
        m.text("OVERFIT", 0.0095, (0.066, y + 0.0092, 0.082), "OF_satin", "#c9ccd0", rot=(-90, 0, 0), depth=0.0003)
        m.text("Z404", 0.017, (0.0, y + 0.0002, 0.062), "OF_satin", "#9aa0a8", rot=(-90, 0, 0), depth=0.0002)
    for k, (z, h, tone) in enumerate(((-0.12, 0.022, "#3f7fd0"), (-0.095, 0.017, "#3f7fd0"), (-0.068, 0.03, STEEL), (-0.036, 0.013, "#1c1d20"), (-0.015, 0.024, "#9ad07a"))):
        m.box((0.018, h, 0.016), (-w / 2 + 0.008, y + h / 2, z), "OF_metal", STEEL, r=0.0008, seg=1)
        m.box((0.0004, h * 0.55, 0.011), (-w / 2 - 0.0012, y + h * 0.5, z), "OF_matte", shade(tone, 0.5), r=0.0)
    # Connecteurs d'alimentation, condensateurs, bobines, pile.
    m.box((0.01, 0.013, 0.052), (w / 2 - 0.008, y + 0.0065, -0.02), "OF_satin", "#0d0d0e", r=0.0006, seg=1)
    m.box((0.02, 0.013, 0.01), (-0.07, y + 0.0065, -d / 2 + 0.008), "OF_satin", "#0d0d0e", r=0.0006, seg=1)
    for k in range(10):
        m.cyl(0.0032, 0.0095, (-0.074 + (0.0 if k < 6 else 0.009 * (k - 5)), y + 0.0048, -0.118 + 0.011 * k if k < 6 else -0.114), "OF_metal", "#5c6168", seg=10, bevel=0.0005)
        m.box((0.0068, 0.0062, 0.0068), (-0.064, y + 0.0031, -0.112 + 0.0085 * k), "OF_satin", "#2c2f34", r=0.0008, seg=1)
    m.cyl(0.01, 0.0032, (0.02, y + 0.0016, 0.12), "OF_chrome", STEEL, seg=20, bevel=0.0005)
    for k in range(4):
        m.box((0.0072, 0.007, 0.0145), (w / 2 - 0.006, y + 0.0035, 0.035 + 0.018 * k), "OF_satin", "#1a1b1e", r=0.0004, seg=1)
    for k in range(14):
        s = m.random.uniform(0.003, 0.009)
        m.box((s, 0.0011, s), (m.random.uniform(-0.03, w / 2 - 0.03), y + 0.0005, m.random.uniform(0.045, d / 2 - 0.02)), "OF_satin", "#0b0c0d", r=0.0)
    m.led((w / 2 - 0.02, y + 0.0005, d / 2 - 0.02), "#3ddc84", 0.003)


def cpu(m, big: bool = False) -> None:
    s = 0.058 if big else 0.04
    m.box((s, 0.0012, s), (0, 0.0006, 0), "OF_satin", "#1d4a33", r=0.0)
    m.box((s * 0.86, 0.0026, s * 0.86), (0, 0.0025, 0), "OF_metal", "#c3c7cc", r=0.0012, seg=2)
    m.box((s * 0.94, 0.0012, s * 0.4), (0, 0.0018, 0), "OF_metal", "#c3c7cc", r=0.0005, seg=1)
    m.text("RAIZEN" if not big else "EPIQUE", s * 0.17, (0, 0.0039, -s * 0.16), "OF_matte", "#4a4e54", rot=(-90, 0, 0), depth=0.0001)
    m.text("9 9950X3D" if not big else "9965", s * 0.1, (0, 0.0039, s * 0.06), "OF_matte", "#4a4e54", rot=(-90, 0, 0), depth=0.0001)
    m.text("MADE IN GARAGE", s * 0.06, (0, 0.0039, s * 0.2), "OF_matte", "#4a4e54", rot=(-90, 0, 0), depth=0.0001)
    m.extrude([(0, 0), (0.004, 0), (0, 0.004)], 0.0004, (-s / 2 + 0.001, 0.0014, s / 2 - 0.001), "OF_brass", GOLD, rot=(-90, 0, 0), r=0.0)


def paste(m) -> None:
    """Une noisette de pâte thermique, en croix parfaite de vidéo de montage."""
    for a in (45, -45):
        m.tube([(-0.009 * math.cos(math.radians(a)), 0.0008, -0.009 * math.sin(math.radians(a))), (0.009 * math.cos(math.radians(a)), 0.0008, 0.009 * math.sin(math.radians(a)))],
               0.0014, "OF_satin", "#a5a9ad", seg=8, smooth=3)
    m.ball((0.007, 0.0034, 0.007), (0, 0.0012, 0), "OF_satin", "#b0b4b8", seg=14)


def cooler(m) -> None:
    """Ventirad tour : semelle, caloducs, ailettes, ventilateur de face."""
    m.box((0.044, 0.012, 0.044), (0, 0.006, 0), "OF_metal", "#b97a4a", r=0.002)
    m.box((0.036, 0.01, 0.08), (0, 0.015, 0), "OF_metal", STEEL, r=0.002)
    for x in (-0.013, 0.0, 0.013):
        for s in (-1, 1):
            m.tube([(x, 0.008, 0), (x, 0.008, s * 0.024), (x, 0.028, s * 0.036), (x, 0.152, s * 0.038)], 0.003, "OF_metal", "#b97a4a", seg=8, smooth=4)
            m.ball(0.0034, (x, 0.1535, s * 0.038), "OF_metal", "#b97a4a", seg=8)
    for k in range(34):
        m.box((0.05, 0.0006, 0.12), (0, 0.044 + 0.0031 * k, 0), "OF_metal", "#c0c4c9" if k % 2 else "#a9aeb4", r=0.0)
    m.box((0.054, 0.004, 0.124), (0, 0.15, 0), "OF_satin", BLACK, r=0.0015)
    m.text("CHILL 9000", 0.013, (0, 0.1523, 0), "OF_satin", "#e8e8e8", rot=(-90, 90, 0), depth=0.0003)
    fan(m, 0.12, (0.039, 0.095, 0), (0, 0, -90), "#1a1b1e")


def ram(m, rgb: bool = False) -> None:
    """Barrette : x = épaisseur, y = hauteur, z = longueur."""
    m.box((0.0013, 0.031, 0.1333), (0, 0.0165, 0), "OF_gloss", "#10151a", r=0.0)
    contacts(m, 0.126, (0, 0.0035, 0), 36)
    for s in (-1, 1):
        m.box((0.0022, 0.029, 0.131), (s * 0.0022, 0.021, 0), "OF_metal", "#33373d", r=0.001, seg=1)
        for k in range(5):
            m.box((0.0008, 0.02, 0.004), (s * 0.0036, 0.021, -0.05 + 0.025 * k), "OF_metal", "#50555c", rot=(18, 0, 0), r=0.0)
        m.text("FUREUR", 0.0085, (s * 0.0034, 0.0235, 0), "OF_satin", "#d8dadd", rot=(0, s * 90, 0), depth=0.0003)
    if rgb:
        m.box((0.006, 0.006, 0.129), (0, 0.0385, 0), "OF_glow", "#b86bff", r=0.0018)
        for k, tone in enumerate(("#ff5d8f", "#ffb35c", "#6bffa8", "#59d8ff")):
            m.box((0.0063, 0.0063, 0.02), (0, 0.0385, -0.052 + 0.034 * k), "OF_glow", tone, r=0.0018)
    else:
        m.box((0.0066, 0.004, 0.131), (0, 0.037, 0), "OF_metal", "#33373d", r=0.0012)


def nvme(m) -> None:
    """SSD M.2 : à plat, connecteur vers −x."""
    m.box((0.08, 0.0009, 0.022), (0.04, 0.0005, 0), "OF_gloss", "#10151a", r=0.0)
    for x, w in ((0.02, 0.014), (0.042, 0.018), (0.064, 0.018)):
        m.box((w, 0.0014, 0.016), (x, 0.0016, 0), "OF_satin", "#0b0c0d", r=0.0)
    m.box((0.05, 0.0002, 0.018), (0.046, 0.0024, 0), "OF_satin", "#e6e4dc", r=0.0)
    m.text("4 To (1 vrai)", 0.0062, (0.046, 0.0026, 0), "OF_matte", "#c23b34", rot=(-90, 0, 0), depth=0.0001)
    for k in range(8):
        m.box((0.004, 0.0011, 0.0016), (0.002, 0.0005, -0.009 + 0.0026 * k), "OF_brass", GOLD, r=0.0)
    m.cyl(0.0028, 0.002, (0.079, 0.0014, 0), "OF_metal", STEEL, seg=10)


def gpu(m, fans: int = 3, tone: str = "#24272c", glow: str = "#ff4a5a", label: str = "GEFARCE") -> None:
    """Carte graphique : z = longueur, y = hauteur (enfichage), ventilateurs vers −x."""
    length = 0.1 + 0.075 * fans
    m.box((0.0016, 0.105, length - 0.012), (0.011, 0.062, 0), "OF_gloss", "#0f1318", r=0.0)
    contacts(m, 0.082, (0.011, 0.0045, -length / 2 + 0.085), 30, height=0.008)
    m.box((0.032, 0.1, length - 0.02), (-0.0095, 0.066, 0), "OF_metal", "#8f959c", r=0.001)
    for k in range(int(length / 0.0045)):
        m.box((0.0326, 0.1006, 0.0011), (-0.0095, 0.066, -length / 2 + 0.013 + 0.0045 * k), "OF_metal", "#3b4046", r=0.0)
    # Carénage percé : cadre en quatre barres et bagues autour des ventilateurs.
    m.box((0.016, 0.012, length), (-0.03, 0.1235, 0), "OF_satin", tone, r=0.004, seg=3)
    m.box((0.016, 0.012, length), (-0.03, 0.0165, 0), "OF_satin", tone, r=0.004, seg=3)
    pitch = (length - 0.03) / fans
    for k in range(fans + 1):
        z = -length / 2 + 0.015 + pitch * k
        m.box((0.013, 0.1, 0.016 if 0 < k < fans else 0.03), (-0.0305, 0.07, z), "OF_satin", tone, r=0.003)
        if 0 < k < fans:
            m.box((0.0005, 0.07, 0.0035), (-0.0372, 0.07, z), "OF_glow", glow, rot=(24, 0, 0), r=0.0)
    for k in range(fans):
        fan(m, min(0.092, pitch * 1.02), (-0.0295, 0.07, -length / 2 + 0.015 + pitch * (k + 0.5)), (0, 0, 90), shade(tone, 0.8), blades=11, thick=0.012)
    # Plaque arrière, logo, connecteur d'alimentation, équerre.
    m.box((0.0022, 0.108, length - 0.004), (0.0135, 0.066, 0), "OF_metal", shade(tone, 1.2), r=0.001, seg=1)
    m.text(label, 0.022, (0.0148, 0.07, 0.0), "OF_satin", "#e8e8ea", rot=(0, 90, 0), depth=0.0004)
    m.box((0.004, 0.0008, 0.07), (-0.012, 0.13, 0.02), "OF_glow", glow, r=0.0)
    m.text(label, 0.016, (-0.013, 0.13, -0.05), "OF_glow", "#ffffff", rot=(-90, 90, 0), depth=0.0004)
    m.box((0.009, 0.013, 0.022), (0.004, 0.121, length / 2 - 0.06), "OF_satin", "#08090a", r=0.0006, seg=1)
    m.box((0.044, 0.122, 0.0014), (-0.01, 0.07, -length / 2 - 0.001), "OF_metal", STEEL, r=0.0)
    for k in range(4):
        m.box((0.015, 0.007, 0.0006), (-0.005, 0.035 + 0.021 * k, -length / 2 - 0.0021), "OF_matte", "#0a0a0b", r=0.0)
        m.box((0.006, 0.013, 0.0006), (-0.024, 0.035 + 0.021 * k, -length / 2 - 0.0021), "OF_matte", "#0a0a0b", r=0.0)


def gpu_server(m) -> None:
    """Accélérateur passif de datacenter : bloc doré, sans ventilateur."""
    m.box((0.036, 0.105, 0.265), (0, 0.068, 0), "OF_metal", "#b08d4a", r=0.003)
    for k in range(9):
        m.box((0.0008, 0.094, 0.003), (-0.018 + 0.004 * k, 0.068, 0.1325), "OF_matte", "#0c0d0e", r=0.0)
    contacts(m, 0.082, (0.011, 0.0045, -0.05), 30, height=0.008)
    m.box((0.0365, 0.02, 0.14), (0, 0.1, 0.01), "OF_satin", "#1a1b1e", r=0.001)
    for s in (-1, 1):
        m.text("NVIDIO H110", 0.014, (s * 0.0187, 0.1, 0.01), "OF_satin", "#e8e8ea", rot=(0, s * 90, 0), depth=0.0003)
    m.box((0.044, 0.118, 0.0014), (0, 0.068, -0.134), "OF_metal", STEEL, r=0.0)
    m.vents(0.03, 0.09, (0, 0.068, -0.135), 14, rot=(0, 180, 0))
    m.box((0.02, 0.012, 0.018), (0.0, 0.112, 0.12), "OF_satin", "#08090a", r=0.0006, seg=1)


def psu(m, tone: str = "#1c1d20", label: str = "850 W") -> None:
    """Bloc ATX : 0,15 (x) × 0,086 (y) × 0,14 (z), ventilateur dessous, prises vers +z."""
    m.box((0.15, 0.086, 0.14), (0, 0.043, 0), "OF_satin", tone, r=0.002)
    m.cyl(0.062, 0.001, (0, -0.0002, 0), "OF_matte", "#050506", seg=32, bevel=0)
    for r in (0.02, 0.034, 0.048, 0.06):
        m.torus(r, 0.0009, (0, -0.0012, 0), "OF_metal", STEEL, seg=32, ring=4)
    for s in (-1, 1):
        m.box((0.0006, 0.05, 0.1), (s * 0.0754, 0.045, 0), "OF_satin", "#e2b63a", r=0.0)
        m.text(label, 0.026, (s * 0.0758, 0.052, 0), "OF_matte", "#17181a", rot=(0, s * 90, 0), depth=0.0003)
        m.text("80+ MAZOUT", 0.0095, (s * 0.0758, 0.031, 0), "OF_matte", "#17181a", rot=(0, s * 90, 0), depth=0.0003)
    for row in range(2):
        for k in range(4):
            m.box((0.024 if k < 3 else 0.03, 0.013, 0.004), (-0.052 + 0.032 * k, 0.03 + 0.025 * row, 0.0705), "OF_satin", "#08090a", r=0.001, seg=1)
    m.vents(0.1, 0.05, (0.014, 0.05, -0.0703), 12, rot=(0, 180, 0), vertical=True)
    m.box((0.03, 0.024, 0.003), (-0.052, 0.055, -0.071), "OF_satin", "#08090a", r=0.002)
    m.box((0.014, 0.022, 0.004), (-0.052, 0.024, -0.0715), "OF_satin", "#b8332f", r=0.002)


def case_frame(m) -> None:
    """Boîtier moyenne tour ouvert à gauche (−x), comme un vrai : 0,215 × 0,47 × 0,45, façade +z."""
    w, h, d = 0.215, 0.47, 0.45
    steel, dark = "#25272b", "#1b1d20"
    m.box((0.002, h - 0.03, d - 0.01), (w / 2 - 0.001, h / 2 + 0.008, 0), "OF_satin", steel, r=0.0)
    m.box((0.0015, 0.34, 0.31), (w / 2 - 0.022, 0.285, -0.055), "OF_satin", dark, r=0.0)
    m.box((w, 0.002, d), (0, 0.022, 0), "OF_satin", steel, r=0.0)
    m.box((w, 0.012, d), (0, h - 0.004, 0), "OF_satin", steel, r=0.003)
    m.vents(0.15, 0.32, (0, h + 0.0005, -0.01), 24, rot=(-90, 0, 0))
    for x in (-w / 2 + 0.007, w / 2 - 0.007):
        for z in (-d / 2 + 0.007, d / 2 - 0.007):
            m.box((0.014, h - 0.03, 0.014), (x, h / 2 + 0.006, z), "OF_satin", steel, r=0.002)
    # Cache d'alimentation, équerres arrière, plaque d'E/S.
    m.box((w - 0.03, 0.0016, d - 0.03), (-0.005, 0.123, 0), "OF_satin", dark, r=0.0)
    m.box((0.0016, 0.1, 0.27), (-w / 2 + 0.008, 0.073, 0.075), "OF_satin", dark, r=0.0)
    m.text("OVERFIT", 0.03, (-w / 2 + 0.0068, 0.073, 0.08), "OF_satin", "#6d7278", rot=(0, -90, 0), depth=0.0004)
    m.box((0.03, 0.34, 0.002), (w / 2 - 0.018, 0.295, -d / 2 + 0.001), "OF_satin", steel, r=0.0)
    m.box((0.05, 0.34, 0.002), (-w / 2 + 0.028, 0.295, -d / 2 + 0.001), "OF_satin", steel, r=0.0)
    m.box((w, 0.1, 0.002), (0, 0.072, -d / 2 + 0.001), "OF_satin", steel, r=0.0)
    for k in range(7):
        m.box((0.115, 0.013, 0.0015), (0.0, 0.142 + 0.0203 * k, -d / 2 + 0.002), "OF_metal", "#7d8389", r=0.0)
    m.box((0.12, 0.022, 0.002), (0.0, 0.445, -d / 2 + 0.001), "OF_satin", steel, r=0.0)
    # Façade ajourée, interrupteur, ports, pieds.
    m.box((w - 0.004, h - 0.03, 0.01), (0, h / 2 + 0.01, d / 2 + 0.006), "OF_satin", dark, r=0.004)
    m.vents(w - 0.05, h - 0.09, (0, h / 2 + 0.004, d / 2 + 0.0115), 40)
    m.cyl(0.008, 0.004, (0.07, h + 0.003, d / 2 - 0.03), "OF_chrome", STEEL, seg=20)
    m.torus(0.0095, 0.0012, (0.07, h + 0.0035, d / 2 - 0.03), "OF_glow", "#59d8ff", seg=24, ring=6)
    for k in range(2):
        m.box((0.014, 0.001, 0.006), (0.035 - 0.022 * k, h + 0.0025, d / 2 - 0.03), "OF_matte", "#2a5fb0", r=0.0)
    for x in (-0.075, 0.075):
        m.box((0.03, 0.02, d - 0.05), (x, 0.011, 0), "OF_rubber", "#121314", r=0.005)
    for y in (0.15, 0.285, 0.42):
        for z in (-0.18, -0.06, 0.06):
            m.cyl(0.003, 0.006, (w / 2 - 0.0255, y, z), "OF_brass", GOLD, axis="x", seg=6, bevel=0)


def case_glass(m) -> None:
    """Vitre latérale, posée dans le repère du boîtier."""
    m.box((0.004, 0.43, 0.436), (0, 0, 0), "OF_glass_dark", "#39424a", r=0.0)
    for y in (-0.205, 0.205):
        for z in (-0.205, 0.205):
            m.cyl(0.008, 0.006, (-0.003, y, z), "OF_chrome", STEEL, axis="x", seg=16)
    for y in (-0.21, 0.21):
        m.box((0.0044, 0.012, 0.436), (0, y, 0), "OF_satin", "#101113", r=0.0)


def cables(m, points, count: int = 4, tones=("#1a1b1e",), r: float = 0.0016, spread=(0, 0, 0.004)) -> None:
    for k in range(count):
        o = k - (count - 1) / 2
        m.tube([(x + spread[0] * o, y + spread[1] * o, z + spread[2] * o) for x, y, z in points], r, "OF_rubber", tones[k % len(tones)], seg=5, smooth=5)


def plug(m, count: int = 6, tone: str = "#1a1b1e", accent: str = "#b04ad0") -> None:
    """Fiche d'alimentation gainée, prête à être branchée (enfichage vers −y)."""
    w = 0.0045 * count
    m.box((w, 0.014, 0.0095), (0, 0.007, 0), "OF_satin", "#0b0c0d", r=0.0008, seg=1)
    m.box((w * 0.3, 0.012, 0.003), (0, 0.01, 0.006), "OF_satin", "#1d1f22", r=0.0006, seg=1)
    for row in (-1, 1):
        for k in range(count):
            x = 0.0045 * (k - (count - 1) / 2)
            m.tube([(x, 0.013, row * 0.0022), (x, 0.03, row * 0.0022), (x * 0.9, 0.055, row * 0.002 - 0.008), (x * 0.7, 0.075, row * 0.002 - 0.03)], 0.0018, "OF_rubber", accent if (k + row) % 3 == 0 else tone, seg=6, smooth=5)
    m.box((w * 1.02, 0.004, 0.0085), (0, 0.032, 0), "OF_satin", "#c9ccd0", r=0.001, seg=1)


def chassis_4u(m) -> None:
    """Châssis serveur 4U sans capot : 0,447 (x) × 0,175 (y) × 0,72 (z), façade +z."""
    w, h, d = 0.447, 0.175, 0.72
    m.box((w, 0.002, d), (0, 0.001, 0), "OF_metal", "#9aa0a6", r=0.0)
    for s in (-1, 1):
        m.box((0.002, h, d), (s * (w / 2 - 0.001), h / 2, 0), "OF_metal", "#9aa0a6", r=0.0)
        m.box((0.006, 0.02, d * 0.94), (s * (w / 2 + 0.003), h / 2, -0.01), "OF_metal", "#7d8389", r=0.001)
        m.box((0.02, h, 0.006), (s * 0.231, h / 2, d / 2), "OF_satin", "#24262a", r=0.001)
        m.tube([(s * 0.228, 0.03, d / 2), (s * 0.228, 0.035, d / 2 + 0.03), (s * 0.228, h - 0.035, d / 2 + 0.03), (s * 0.228, h - 0.03, d / 2)], 0.004, "OF_metal", STEEL, seg=8)
        m.screws([(s * 0.236, 0.02, d / 2 + 0.004), (s * 0.236, h - 0.02, d / 2 + 0.004)], 0.0035)
    m.box((w, h, 0.004), (0, h / 2, d / 2 - 0.002), "OF_satin", "#1b1d20", r=0.0)
    for i in range(6):
        for j in range(3):
            x, y = -0.182 + 0.0725 * i, 0.032 + 0.055 * j
            m.box((0.068, 0.049, 0.008), (x, y, d / 2 + 0.002), "OF_satin", "#33363b", r=0.0015, seg=1)
            m.vents(0.04, 0.036, (x - 0.006, y, d / 2 + 0.006), 6)
            m.led((x + 0.027, y + 0.015, d / 2 + 0.006), "#3ddc84" if (i + j) % 4 else "#4aa8ff", 0.0035)
    m.box((w, 0.05, 0.002), (0, 0.15, -d / 2 + 0.001), "OF_metal", "#9aa0a6", r=0.0)
    for k in range(8):
        m.box((0.004, 0.125, 0.002), (-0.1705 + 0.038 * k + 0.012, 0.0625, -d / 2 + 0.001), "OF_metal", "#9aa0a6", r=0.0)
    m.box((0.11, 0.002, 0.24), (0.165, 0.09, -d / 2 + 0.12), "OF_metal", "#8a9096", r=0.0)
    m.box((0.002, 0.09, 0.24), (0.11, 0.045, -d / 2 + 0.12), "OF_metal", "#8a9096", r=0.0)
    for x in (-0.18, -0.06, 0.06, 0.18):
        m.box((0.003, 0.11, 0.05), (x, 0.055, 0.19), "OF_metal", "#7d8389", r=0.0)


def server_lid(m) -> None:
    m.box((0.449, 0.002, 0.718), (0, 0.001, 0), "OF_metal", "#a4a9ae", r=0.0)
    for s in (-1, 1):
        m.box((0.002, 0.014, 0.718), (s * 0.2245, -0.006, 0), "OF_metal", "#a4a9ae", r=0.0)
    m.box((0.12, 0.0015, 0.05), (0, 0.0026, -0.12), "OF_satin", "#1b1d20", r=0.002)
    m.text("NE PAS OUVRIR (DESOLE)", 0.018, (0, 0.0023, 0.12), "OF_matte", "#b8332f", rot=(-90, 0, 0), depth=0.0003)
    m.box((0.2, 0.0004, 0.13), (-0.08, 0.0022, 0.24), "OF_matte", "#e8e6dc", r=0.0)
    for k in range(7):
        m.box((0.16 - 0.02 * (k % 3), 0.0004, 0.005), (-0.085, 0.0025, 0.195 + 0.015 * k), "OF_matte", "#55585e", r=0.0)
    m.vents(0.32, 0.09, (0, 0.0022, -0.27), 10, rot=(-90, 0, 0))


def server_psu(m) -> None:
    """Alimentation à chaud : 0,085 (x) × 0,04 (y) × 0,2 (z), poignée vers −z."""
    m.box((0.085, 0.04, 0.2), (0, 0.02, 0), "OF_metal", "#9aa0a6", r=0.001)
    m.box((0.085, 0.04, 0.004), (0, 0.02, -0.102), "OF_satin", "#24262a", r=0.001)
    m.vents(0.04, 0.03, (0.014, 0.02, -0.1045), 6, rot=(0, 180, 0))
    m.box((0.024, 0.022, 0.003), (-0.026, 0.018, -0.105), "OF_matte", "#070708", r=0.002)
    m.tube([(0.038, 0.034, -0.103), (0.038, 0.034, -0.13), (0.004, 0.034, -0.13), (0.004, 0.034, -0.103)], 0.0025, "OF_satin", "#c9812c", seg=8)
    m.box((0.05, 0.0005, 0.08), (0, 0.0402, 0.02), "OF_satin", "#e2b63a", r=0.0)
    m.text("2000 W", 0.018, (0, 0.0406, 0.02), "OF_matte", "#17181a", rot=(-90, 0, 0), depth=0.0002)
    m.box((0.05, 0.006, 0.014), (0, 0.02, 0.105), "OF_brass", GOLD, r=0.0)


def server_heatsink(m) -> None:
    m.box((0.078, 0.006, 0.1), (0, 0.003, 0), "OF_metal", "#b97a4a", r=0.001)
    for k in range(27):
        m.box((0.0009, 0.058, 0.1), (-0.0365 + 0.0028 * k, 0.035, 0), "OF_metal", "#b0b5ba", r=0.0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.cyl(0.004, 0.014, (sx * 0.036, 0.013, sz * 0.045), "OF_chrome", STEEL, seg=12)


def fan_module(m) -> None:
    """Ventilateur de châssis débrochable (flux selon z)."""
    fan(m, 0.112, (0, 0.06, 0), (90, 0, 0), "#1a1b1e", thick=0.038)
    m.box((0.118, 0.006, 0.044), (0, 0.119, 0), "OF_satin", "#c9812c", r=0.002)
    m.box((0.03, 0.014, 0.012), (0, 0.129, 0), "OF_satin", "#c9812c", r=0.003)
