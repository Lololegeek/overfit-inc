"""Carrosseries et roues partagées par les véhicules."""

from __future__ import annotations

import math

import kit

BLACK = "#17181a"
RUBBER = "#1b1b1d"
CHROME = "#d3d6da"


def curve(points, x: float) -> float:
    """Courbe douce passant par des points (x, y) triés."""
    if x <= points[0][0]:
        return points[0][1]
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if x <= x1:
            t = (x - x0) / (x1 - x0)
            t = t * t * (3 - 2 * t) * 0.5 + t * 0.5
            return y0 + (y1 - y0) * t
    return points[-1][1]


def wheel(m, at=(0, 0, 0), r: float = 0.31, w: float = 0.2, rim: str = "#c3c7cc", spokes: int = 5, seg: int = 32) -> None:
    """Roue d'axe x, la même des deux côtés : pneu à sculptures, jante alliage, disque."""
    with m.push(at):
        h = w / 2
        tyre = [(r * 0.66, -h * 0.82), (r * 0.72, -h * 0.98), (r * 0.86, -h), (r * 0.95, -h * 0.9), (r * 0.995, -h * 0.72)]
        for k in range(3):
            y = -h * 0.5 + k * h * 0.5
            tyre += [(r, y + h * 0.2), (r * 0.97, y + h * 0.23), (r * 0.97, y + h * 0.29)] if k < 2 else []
        tyre += [(r * 0.995, h * 0.72), (r * 0.95, h * 0.9), (r * 0.86, h), (r * 0.72, h * 0.98), (r * 0.66, h * 0.82)]
        m.lathe(tyre, mat="OF_rubber", color=RUBBER, seg=seg, rot=(0, 0, -90), sharp=30)
        m.lathe([(r * 0.62, -h * 0.7), (r * 0.69, -h * 0.86), (r * 0.69, -h * 0.8), (r * 0.64, -h * 0.66), (r * 0.6, 0), (r * 0.64, h * 0.66), (r * 0.69, h * 0.8), (r * 0.69, h * 0.86), (r * 0.62, h * 0.7)],
                mat="OF_metal", color=rim, seg=seg, rot=(0, 0, -90))
        m.lathe([(0, -h * 0.12), (r * 0.5, -h * 0.12), (r * 0.5, h * 0.12), (0, h * 0.12)], mat="OF_metal", color="#6f7479", seg=seg // 2, rot=(0, 0, -90))
        m.cyl(r * 0.63, h * 0.06, (0, 0, 0), "OF_matte", "#0c0c0d", axis="x", seg=20, bevel=0)
        for side in (-1, 1):
            for k in range(spokes):
                for lean in (-1, 1):
                    with m.push((side * h * 0.66, 0, 0), (math.degrees(2 * math.pi * k / spokes), 0, 0)):
                        m.box((h * 0.22, r * 0.52, r * 0.085), (side * -h * 0.06, r * 0.4, lean * r * 0.085), "OF_metal", rim, rot=(lean * 11, 0, side * -7), r=r * 0.01, seg=1)
            m.cyl(r * 0.17, h * 0.3, (side * h * 0.62, 0, 0), "OF_metal", rim, axis="x", bevel=r * 0.02, seg=16)
            m.cyl(r * 0.08, h * 0.05, (side * h * 0.79, 0, 0), "OF_gloss", "#1b1d22", axis="x", seg=12)
            for k in range(5):
                a = 2 * math.pi * k / 5 + 0.3
                m.cyl(r * 0.018, h * 0.08, (side * h * 0.78, r * 0.12 * math.sin(a), r * 0.12 * math.cos(a)), "OF_chrome", "#8d9297", axis="x", seg=6, bevel=0)


def car(m, length: float, axle: float, sedan: bool, wheels: bool, plate: str) -> None:
    """Citadine ou berline : coque tendue sur des sections, vitrage séparé,
    habitacle sombre, joints de portes, optiques et boucliers."""
    half = length / 2
    k = half / 1.85
    deck = [(-1.85, 0.66), (-1.8, 0.8), (-1.68, 0.885 if not sedan else 0.9), (-1.2, 0.93), (0.7, 0.92), (1.05, 0.895), (1.45, 0.82), (1.7, 0.735), (1.82, 0.64), (1.85, 0.58)]
    width = [(-1.85, 0.68), (-1.8, 0.76), (-1.6, 0.835), (-1.1, 0.875), (0.0, 0.885), (1.1, 0.875), (1.5, 0.83), (1.72, 0.74), (1.82, 0.62), (1.85, 0.52)]
    belly = [(-1.85, 0.42), (-1.75, 0.3), (-1.55, 0.21), (1.55, 0.2), (1.75, 0.26), (1.85, 0.38)]
    arch = 0.365

    def wide(z):
        flare = max(max(0.0, 1 - abs(abs(z) - axle) / 0.6) ** 2 * 0.022, 0.0)
        return curve(width, z / k) + flare

    def low(z):
        base = curve(belly, z / k)
        d = min(abs(z - axle), abs(z + axle))
        return max(base, 0.31 + math.sqrt(arch * arch - d * d)) if d < arch else base

    stations = {-half + length * i / 34 for i in range(35)}
    for a in (-axle, axle):
        stations = {z for z in stations if abs(abs(z - a) - arch) > 0.03}
        stations |= {a + arch * math.sin(math.pi / 2 * s / 7) for s in range(-7, 8)} | {a - arch - 0.004, a + arch + 0.004}
    sections = []
    for z in sorted(stations):
        w, top, bottom = wide(z), curve(deck, z / k), low(z)
        right = [(0.0, bottom), (w * 0.86, bottom), (w * 0.955, bottom + 0.012)]
        for level, bulge in ((0.3, 0.972), (0.4, 0.985), (0.5, 0.993), (0.585, 1.0), (0.625, 0.988), (0.7, 0.99), (0.77, 0.985)):
            y = level if top > 0.9 else 0.2 + (level - 0.2) * (top - 0.2) / 0.72
            right.append((w * bulge, max(y, bottom + 0.014 + level * 0.002)))
        right += [(w * 0.965, max(top - 0.055, bottom + 0.02)), (w * 0.93, top - 0.022), (w * 0.87, top - 0.004), (w * 0.62, top + 0.012), (w * 0.3, top + 0.022), (0.0, top + 0.025)]
        ring = right + [(-x, y) for x, y in reversed(right[1:-1])]
        sections.append([(x, y, z) for x, y in ring])
    m.loft(sections, mat="Paint_gloss", color="#f2f2f2", sharp=34)

    # Passages de roue, bas de caisse, joints.
    for a in (-axle, axle):
        m.cyl(arch - 0.006, 1.72, (0, 0.31, a), "OF_rubber", "#0c0c0d", axis="x", seg=36, bevel=0, caps=False)
        m.box((1.0, 0.5, arch * 1.8), (0, 0.5, a), "OF_matte", "#0c0c0d", r=0.0)
        for side in (-1, 1):
            m.tube([(side * (wide(a) + 0.002), 0.31 + (arch + 0.008) * math.sin(t), a + (arch + 0.008) * math.cos(t)) for t in (math.pi * s / 16 for s in range(-1, 18))], 0.013, "OF_rubber", "#1a1b1d", seg=6)
    m.box((1.5, 0.05, 2 * axle - 0.8), (0, 0.2, 0), "OF_matte", "#0e0e0f", r=0.01)
    for side in (-1, 1):
        m.box((0.05, 0.075, 2 * axle - 2 * arch - 0.03), (side * 0.862, 0.235, 0), "OF_rubber", "#1a1b1d", r=0.015)

    def seam(z0, z1, y0, y1):
        for side in (-1, 1):
            m.tube([(side * (wide(z0 + (z1 - z0) * t) * 0.992), y0 + (y1 - y0) * t, z0 + (z1 - z0) * t) for t in (0, 0.25, 0.5, 0.75, 1)], 0.0045, "OF_matte", "#08080a", seg=4)
    front, middle, rear = 0.68 * k, -0.2 * k, -0.86 * k if sedan else -0.2 * k
    doors = (front, middle, rear) if sedan else (front, middle - 0.12)
    for z in doors:
        seam(z, z, 0.3, 0.9)
    seam(doors[-1], front, 0.285, 0.285)
    for z in doors[1:]:
        for side in (-1, 1):
            m.box((0.022, 0.02, 0.15), (side * (wide(z) + 0.008), 0.745, z + 0.13), "Paint_gloss", "#dedede", r=0.007)
            m.box((0.006, 0.03, 0.11), (side * (wide(z) - 0.004), 0.74, z + 0.13), "OF_matte", "#0a0a0b", r=0.002)
    hood = 0.93 * k
    m.tube([(x * wide(hood) * 0.9, curve(deck, hood / k) + 0.021 - 0.03 * abs(x) ** 3, hood + 0.05 * x * x) for x in (-1, -0.6, 0, 0.6, 1)], 0.005, "OF_matte", "#08080a", seg=4)
    for side in (-1, 1):
        m.tube([(side * wide(z) * 0.9, curve(deck, z / k) - 0.008, z) for z in (hood + 0.05, 1.25 * k, 1.45 * k, 1.62 * k)], 0.004, "OF_matte", "#08080a", seg=4)
        m.tube([(side * 0.3, curve(deck, z / k) + 0.021, z) for z in (hood + 0.04, 1.2 * k, 1.45 * k, 1.66 * k)], 0.012, "Paint_gloss", "#f2f2f2", seg=8)

    cabin(m, k, sedan)
    face(m, k, half, wide, sedan, plate)
    if wheels:
        for x in (-0.8, 0.8):
            for z in (-axle, axle):
                wheel(m, (x, 0.31, z), seg=24)


def cabin(m, k: float, sedan: bool) -> None:
    """Vitrage et pavillon : une peau dont les montants sont peints et les vitres en retrait."""
    import bmesh

    rear0, rear1 = (-1.32 * k, -0.78 * k) if sedan else (-1.66 * k, -1.3 * k)
    rows = [(0.0, 0.0), (0.06, 0.05), (0.35, 0.33), (0.65, 0.63), (0.9, 0.88), (1.0, 1.0)]
    side = [0.0, 0.09, 0.25, 0.4, 0.485, 0.535, 0.65, 0.78, 0.9 if sedan else 0.84, 1.0]

    def ring(t: float, inset: float) -> list:
        ease = t ** 1.12
        hx = 0.795 - 0.2 * t ** 1.35 - inset
        zf = (0.98 - 0.72 * ease) * k - inset
        zr = rear0 + (rear1 - rear0) * ease + inset
        y = 0.915 + 0.5 * t
        rc, bow = 0.1, 0.07
        points = [(-hx + rc + (2 * hx - 2 * rc) * i / 8, zf) for i in range(9)]
        points += [(hx - rc + rc * math.sin(a), zf - rc + rc * math.cos(a)) for a in (math.pi / 2 * i / 4 for i in range(1, 4))]
        points += [(hx, zf - rc + (zr + rc - zf + rc) * s) for s in side]
        points += [(hx - rc + rc * math.cos(a), zr + rc - rc * math.sin(a)) for a in (math.pi / 2 * i / 4 for i in range(1, 4))]
        points += [(hx - rc - (2 * hx - 2 * rc) * i / 8, zr) for i in range(9)]
        points += [(-hx + rc - rc * math.sin(a), zr + rc - rc * math.cos(a)) for a in (math.pi / 2 * i / 4 for i in range(1, 4))]
        points += [(-hx, zr + rc + (zf - rc - zr - rc) * (1 - s)) for s in reversed(side)]
        points += [(-hx + rc - rc * math.cos(a), zf - rc + rc * math.sin(a)) for a in (math.pi / 2 * i / 4 for i in range(1, 4))]
        result = []
        for x, z in points:
            u = min(1.0, abs(x) / hx)
            result.append((x, y, z - bow * u * u * (1 if z > 0 else -0.6)))
        return result

    ns = len(side)
    painted = set()
    first = 8
    painted |= set(range(first, first + 5))                      # montant avant droit
    painted |= {first + 4 + 4}                                   # montant central droit
    start = first + 4 + ns - 1
    painted |= set(range(start - 1, start + 5))                  # custode droite
    left = start + 4 + 8
    painted |= set(range(left, left + 6))                        # custode gauche
    painted |= {left + 4 + (ns - 1) - 5}
    painted |= set(range(left + 4 + ns - 1, left + 4 + ns - 1 + 5))
    shells = {"Paint_gloss": (bmesh.new(), 0.0), "OF_glass_dark": (bmesh.new(), 0.012), "OF_rubber": (bmesh.new(), 0.005)}
    for mat, (bm, inset) in shells.items():
        loops = [[bm.verts.new(p) for p in ring(t, inset)] for t, _u in rows]
        count = len(loops[0])
        for row in range(len(rows) - 1):
            for i in range(count):
                paint = row in (0, len(rows) - 2) or i in painted
                if (mat == "Paint_gloss") == paint and mat != "OF_rubber" or (mat == "OF_rubber" and paint and row not in (0, len(rows) - 2) and (i + 1) % count not in painted | {-1}):
                    j = (i + 1) % count
                    bm.faces.new((loops[row][i], loops[row][j], loops[row + 1][j], loops[row + 1][i]))
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        color = {"Paint_gloss": "#f2f2f2", "OF_glass_dark": "#1c262d", "OF_rubber": "#101113"}[mat]
        for f in bm.faces:
            centre = f.calc_center_median()
            f.normal_update()
            # Faces tournées vers l'extérieur de l'habitacle.
            away = centre - type(centre)((0, 1.0, (rear0 + 0.98 * k) / 2))
            if f.normal.dot(away) < 0:
                f.normal_flip()
        m.add(bm, mat, color, sharp=32)
    # Pavillon bombé.
    roof = []
    for grow, up in ((1.0, 0.0), (0.985, 0.018), (0.9, 0.034), (0.6, 0.046), (0.2, 0.05)):
        base = ring(1.0, 0.0)
        cz = sum(p[2] for p in base) / len(base)
        roof.append([(x * grow, y + up, cz + (z - cz) * grow) for x, y, z in base])
    m.loft(roof, mat="Paint_gloss", color="#f2f2f2", sharp=50)
    for s in (-1, 1):
        m.tube([(s * 0.5, 1.445, 0.1 * k), (s * 0.52, 1.452, -0.4 * k), (s * 0.5, 1.445, (rear1 / k + 0.12) * k)], 0.009, "OF_rubber", "#141516", seg=6, smooth=4)
    # Habitacle : plancher sombre à hauteur de vitre, sièges, volant.
    centre = (0.9 * k + rear0) / 2
    m.box((1.4, 0.02, (0.9 * k - rear0) * 0.93), (0, 0.948, centre), "OF_matte", "#0b0b0d", r=0.0)
    for s in (-1, 1):
        m.cushion((0.42, 0.13, 0.42), (s * 0.33, 1.05, -0.22 * k), "OF_leather", "#2a2b2f", rot=(78, 0, 0), puff=0.2, n=6)
        m.cushion((0.24, 0.09, 0.15), (s * 0.33, 1.27, -0.27 * k), "OF_leather", "#2a2b2f", rot=(82, 0, 0), puff=0.3, n=5)
    m.cushion((1.12, 0.13, 0.3), (0, 1.0, -0.88 * k), "OF_leather", "#2a2b2f", rot=(74, 0, 0), puff=0.15, n=6)
    m.box((1.24, 0.07, 0.24), (0, 0.97, 0.56 * k), "OF_rubber", "#1a1b1d", r=0.03, seg=3)
    m.torus(0.17, 0.014, (0.33, 1.04, 0.33 * k), "OF_rubber", "#101113", rot=(68, 0, 0), seg=24, ring=8)
    m.box((0.2, 0.055, 0.025), (0, 1.335, 0.24 * k), "OF_rubber", "#101113", r=0.012)
    for s in (-1, 1):
        m.tube([(s * 0.74, 0.96, 0.6 * k), (s * 0.86, 0.985, 0.6 * k)], 0.014, "OF_rubber", "#141516", seg=8)
        m.ball((0.17, 0.115, 0.1), (s * 0.915, 1.0, 0.6 * k), "Paint_gloss", "#f2f2f2", seg=18)
        m.ball((0.145, 0.092, 0.02), (s * 0.915, 1.0, 0.6 * k - 0.044), "OF_chrome", "#aab4bc", seg=16)
        m.tube([(s * 0.12 - 0.1, 0.955, 0.96 * k), (s * 0.3 - 0.05, 1.0, 0.9 * k), (s * 0.3 + 0.16, 1.03, 0.845 * k)], 0.006, "OF_rubber", "#0c0c0d", seg=5)
    m.tube([(0, 1.46, (rear1 / k + 0.15) * k), (0, 1.56, (rear1 / k + 0.02) * k)], 0.004, "OF_rubber", "#101113", seg=6, r_end=0.002)


def face(m, k: float, half: float, wide, sedan: bool, plate: str) -> None:
    """Boucliers, calandre, optiques, plaques, échappement."""
    def skirt(front: bool, y0: float, y1: float, grow: float, reach: float, mat: str, color: str) -> None:
        sign = 1 if front else -1
        zs = [reach + (1.85 - reach) * t for t in (0, 0.3, 0.55, 0.75, 0.9, 1.0)]
        contour = [(wide(sign * z * k) + grow, sign * (z * k + (grow if t == 5 else grow * 0.6))) for t, z in enumerate(zs)]
        inner = [(max(0.05, x - 0.06), z - sign * 0.05) for x, z in contour]
        ring_out = [(-x, z) for x, z in contour] + [(x, z) for x, z in reversed(contour)]
        ring_in = [(-x, z) for x, z in inner] + [(x, z) for x, z in reversed(inner)]
        outline = ring_out + list(reversed(ring_in))
        rows = [[(x, y, z) for x, z in outline] for y in (y0, y0 + 0.012, y1 - 0.012, y1)]
        m.loft(rows, mat=mat, color=color, caps=False, sharp=40)
    skirt(True, 0.23, 0.36, 0.012, 1.58, "OF_rubber", "#1a1b1d")
    skirt(False, 0.26, 0.42, 0.012, 1.58, "OF_rubber", "#1a1b1d")
    nose = half + 0.004
    m.box((0.78, 0.085, 0.02), (0, 0.5, nose), "OF_matte", "#09090a", r=0.02, seg=3)
    for i in range(4):
        m.box((0.74, 0.006, 0.012), (0, 0.472 + 0.019 * i, nose + 0.008), "OF_chrome", "#8e9399", r=0.002, seg=1)
    m.torus(0.038, 0.006, (0, 0.565, nose - 0.002), "OF_chrome", CHROME, axis="z", seg=24, ring=8)
    m.text("O", 0.036, (0, 0.565, nose + 0.002), "OF_chrome", CHROME, depth=0.003)
    m.box((0.62, 0.06, 0.015), (0, 0.3, nose + 0.012), "OF_matte", "#060607", r=0.012)
    for s in (-1, 1):
        lamp = 1.69 * k
        x = s * 0.63
        turn = s * 38
        with m.push((x, 0.635, lamp), (-8, turn, 0)):
            m.ball((0.3, 0.115, 0.16), (0, 0, 0), "OF_gloss", "#111215", seg=24)
            m.ball((0.29, 0.108, 0.165), (0, 0, 0.012), "OF_glass", "#ffffff", seg=24)
            for side in (-0.055, 0.045):
                m.cyl(0.036, 0.02, (side, 0.0, 0.07), "OF_chrome", CHROME, axis="z", seg=20, bevel=0.004)
                m.ball(0.026, (side, 0.0, 0.075), "OF_chrome", "#f2f6fa", seg=14)
            m.box((0.17, 0.008, 0.01), (0, -0.038, 0.07), "OF_glow", "#f2f8ff", r=0.002, seg=1)
        m.box((0.1, 0.022, 0.015), (s * 0.56, 0.33, 1.822 * k), "OF_glow", "#a86a1c", rot=(0, s * 30, 0), r=0.004)
        tail = -1.745 * k
        with m.push((s * 0.7, 0.745, tail), (4, s * -30 + 180, 0)):
            m.box((0.19, 0.125, 0.05), (0, 0, 0), "OF_gloss", "#5f0d10", r=0.018, seg=3)
            m.box((0.15, 0.022, 0.004), (0, 0.032, 0.026), "OF_glow", "#c01c1c", r=0.004)
            m.box((0.15, 0.018, 0.004), (0, -0.004, 0.026), "OF_gloss", "#d98a2c", r=0.004)
            m.box((0.15, 0.018, 0.004), (0, -0.036, 0.026), "OF_gloss", "#e6e6e4", r=0.004)
        m.box((0.13, 0.016, 0.006), (s * 0.45, 0.34, -half - 0.013), "OF_gloss", "#a01818", r=0.003)
    for z, turn, y in ((half + 0.026, 0, 0.405), (-half - 0.014, 180, 0.56)):
        with m.push((0, y, z), (0, turn, 0)):
            m.box((0.46, 0.1, 0.01), (0, 0, 0), "OF_satin", "#f0efe8", r=0.004)
            for s in (-1, 1):
                m.box((0.04, 0.094, 0.002), (s * 0.207, 0, 0.0055), "OF_satin", "#1f3f9a", r=0.0)
            m.text(plate, 0.062, (0, 0, 0.0055), "OF_matte", "#121214", depth=0.0008)
    m.cyl(0.026, 0.12, (-0.46, 0.27, -half + 0.0), "OF_chrome", "#a9adb2", axis="z", seg=18)
    m.cyl(0.02, 0.004, (-0.46, 0.27, -half - 0.061), "OF_matte", "#060606", axis="z", seg=16, bevel=0)
    m.text("OVERFIT" if not sedan else "BERLINE", 0.05, (0.3, 0.66, -half - 0.002), "OF_chrome", CHROME, rot=(0, 180, 0), depth=0.003)
