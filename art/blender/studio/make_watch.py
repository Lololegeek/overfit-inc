"""La montre du joueur : boîtier de plongée en acier, bracelet surpiqué, et ses
deux aiguilles. Repère du poignet : dos de la main vers +y, coude vers +z."""

from __future__ import annotations

import math

from mathutils import Vector

from kit import smooth_path
from registry import model

STEEL = "#aab0b8"
DARK = "#16171c"
RUBBER = "#202127"
LUME = "#9df5dc"
ACCENT = "#8f7ae8"
# Demi-largeurs du poignet nu, place de la montre le long du bras (repris par `WristWatch`).
WIDE, TALL = 0.0268, 0.0218
ALONG = 0.026
BASE = 0.0212
DIAL = BASE + 0.0094
# Une corne vue de profil : fondue dans la carrure, elle plonge vers le poignet.
HORN = [(0.0090, 0.0010), (0.0165, 0.0008), (0.0200, -0.0008), (0.0220, -0.0036), (0.0238, -0.0034), (0.0240, -0.0006),
        (0.0226, 0.0026), (0.0198, 0.0050), (0.0160, 0.0062), (0.0090, 0.0064)]


def _line() -> list[tuple[Vector, Vector]]:
    """Le bracelet vu en coupe : il sort de sous le boîtier, passe entre les cornes et
    fait le tour du poignet.
    Points sur la peau et direction du dehors."""
    points = [(0.0135, 0.0206, 0), (0.0186, 0.0201, 0), (0.0226, 0.0166, 0), (0.0254, 0.0112, 0)]
    for angle in range(0, -181, -15):
        a = math.radians(angle)
        points.append((math.cos(a) * WIDE, math.sin(a) * TALL, 0))
    points += [(-0.0254, 0.0112, 0), (-0.0226, 0.0166, 0), (-0.0186, 0.0201, 0), (-0.0135, 0.0206, 0)]
    path = smooth_path(points, 3)
    result = []
    for k, at in enumerate(path):
        way = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        result.append((at, Vector((-way.y, way.x, 0))))
    return result


def _half(share: float) -> float:
    """Il s'affine vers la boucle, sous le poignet."""
    return 0.0110 - 0.0024 * math.sin(math.pi * share)


def _thick(share: float) -> float:
    return 0.0031 - 0.0008 * math.sin(math.pi * share)


def _strap(m) -> None:
    line = _line()
    rows = []
    for k, (at, out) in enumerate(line):
        share = k / (len(line) - 1)
        half, thick = _half(share), _thick(share)
        rows.append([tuple(at + out * lift + Vector((0, 0, ALONG + z))) for z, lift in (
            (-half, 0.0002), (-half, thick * 0.6), (-half * 0.86, thick), (half * 0.86, thick), (half, thick * 0.6), (half, 0.0002))])
    m.loft(rows, mat="OF_rubber", color=RUBBER, sharp=50)
    for edge in (-1, 1):
        path = [tuple(at + out * (_thick(k / (len(line) - 1)) + 0.0001) + Vector((0, 0, ALONG + edge * _half(k / (len(line) - 1)) * 0.74)))
                for k, (at, out) in enumerate(line)][2:-2:2]
        m.stitches(path, color=ACCENT, step=0.0052, length=0.0031, r=0.00042, smooth=2)


def _buckle(m) -> None:
    """Boucle ardillon et passant, sous le poignet."""
    y = -TALL - 0.0030
    for z in (-0.0108, 0.0108):
        m.box((0.013, 0.0024, 0.0019), (0, y, ALONG + z), "OF_metal", STEEL, r=0.0007)
    for x in (-0.0058, 0.0058):
        m.box((0.0019, 0.0024, 0.0224), (x, y, ALONG), "OF_metal", STEEL, r=0.0007)
    m.box((0.0125, 0.0011, 0.0017), (0, y - 0.0009, ALONG), "OF_metal", STEEL, r=0.0004)
    a = math.radians(-58)
    m.box((0.0052, 0.0026, 0.0204), (math.cos(a) * (WIDE + 0.002), math.sin(a) * (TALL + 0.002), ALONG), "OF_rubber", RUBBER, r=0.0009, rot=(0, 0, 37))


def _case(m) -> None:
    # Hauteurs comptées depuis le fond du boîtier, posé sur le poignet.
    with m.push(at=(0, BASE, ALONG)):
        # Carrure polie, puis lunette crantée.
        m.lathe([(0.0, 0.0), (0.0165, 0.0), (0.0186, 0.0008), (0.0195, 0.0024), (0.0196, 0.0064), (0.0190, 0.0076), (0.0182, 0.0078)],
                mat="OF_metal", color=STEEL, seg=56, sharp=30)
        m.lathe([(0.0182, 0.0076), (0.0193, 0.0079), (0.0194, 0.0100), (0.0188, 0.0108), (0.0176, 0.0111)], mat="OF_metal", color=DARK, seg=96, sharp=25,
                wave=lambda a, y: 1.0 + (0.012 * math.cos(a * 24) if y < 0.0102 else 0.0))
        m.lathe([(0.0176, 0.0111), (0.0160, 0.0107), (0.0156, 0.0103), (0.0154, 0.0092)], mat="OF_metal", color=STEEL, seg=56, sharp=30)
        m.lathe([(0.0156, 0.0092), (0.0, 0.0092)], mat="OF_matte", color="#0d1016", seg=40)
        # Cornes : elles descendent du boîtier vers le bracelet.
        for x in (-1, 1):
            for z in (-1, 1):
                m.extrude([(px * x, py) for px, py in HORN[::x]], 0.0030, (0, 0, z * 0.0131), mat="OF_metal", color=STEEL, r=0.0006)
        # Couronne à trois heures, entre ses deux protections.
        m.cyl(0.0027, 0.0034, (0, 0.0044, -0.0214), "OF_metal", STEEL, axis="z", bevel=0.0006, seg=18)
        m.cyl(0.0019, 0.0005, (0, 0.0044, -0.0233), "OF_metal", ACCENT, axis="z", bevel=0.0001, seg=16)
        for x in (-1, 1):
            m.box((0.0028, 0.0046, 0.0042), (x * 0.0045, 0.0042, -0.0197), "OF_metal", STEEL, r=0.0012)


def _dial(m) -> None:
    """Dans ce repère, midi est vers +y et le cadran regarde +z."""
    with m.push(at=(0, DIAL, ALONG), rot=(0, 90, 0)):
        m.push(rot=(-90, 0, 0))
        for k in range(60):
            a = math.radians(90 - k * 6)
            if k % 5:
                m.tile(0.00028, 0.0009, (math.cos(a) * 0.0148, math.sin(a) * 0.0148, 0.0001), "OF_matte", "#c9ced8", rot=(0, 0, -k * 6))
            elif k % 15 == 0 and k != 15:
                for shift in ((-0.0007, 0.0007) if k == 0 else (0.0,)):
                    m.box((0.0010, 0.0034, 0.0005), (math.cos(a) * 0.0127 + shift * math.sin(a), math.sin(a) * 0.0127, 0.0003), "OF_glow", LUME, r=0.0001,
                          rot=(0, 0, -k * 6), seg=1)
            elif k != 15:
                m.cyl(0.00088, 0.0005, (math.cos(a) * 0.0129, math.sin(a) * 0.0129, 0.0003), "OF_glow", LUME, axis="z", bevel=0.0001, seg=14)
        # Guichet de date, à trois heures.
        m.box((0.0040, 0.0030, 0.0003), (0.0119, 0, 0.0001), "OF_metal", STEEL, r=0.0001, seg=1)
        m.tile(0.0034, 0.0024, (0.0119, 0, 0.0003), "OF_matte", "#eceae2")
        m.text("31", 0.0022, (0.0119, 0, 0.00032), "OF_matte", "#17181c", depth=0.00004)
        # Le triangle lumineux de la lunette, à midi.
        m.extrude([(-0.0011, 0.0009), (0.0011, 0.0009), (0, -0.0010)], 0.0003, (0, 0.0171, 0.0017), mat="OF_glow", color=LUME, r=0.0001)
        m.text("OVERFIT", 0.0027, (0, 0.0066, 0.0001), "OF_satin", "#f2f3f7", depth=0.00015)
        m.text("SUR-APPRISE", 0.0014, (0, -0.0060, 0.0001), "OF_satin", "#c3b8f5", depth=0.0001)
        m.text("À 300 M", 0.0014, (0, -0.0080, 0.0001), "OF_satin", "#c3b8f5", depth=0.0001)
        m.stack.pop()


@model("vr")
def wrist_watch(m) -> None:
    _strap(m)
    _buckle(m)
    _case(m)
    _dial(m)


def _hand(m, long: float, wide: float, height: float, tip: str) -> None:
    m.extrude([(-wide * 0.5, -0.0026), (wide * 0.5, -0.0026), (wide * 0.5, long * 0.86), (0, long), (-wide * 0.5, long * 0.86)], 0.0003, (0, 0, height),
              mat="OF_metal", color="#dfe3ea", r=0.0001, seg=1)
    m.extrude([(-wide * 0.28, 0.0026), (wide * 0.28, 0.0026), (wide * 0.28, long * 0.82), (0, long * 0.92), (-wide * 0.28, long * 0.82)], 0.0001,
              (0, 0, height + 0.0002), mat="OF_glow", color=tip, r=0.00002, seg=1)


@model("vr")
def watch_hour_hand(m) -> None:
    """Petite aiguille : midi vers +y, vue depuis +z."""
    _hand(m, 0.0084, 0.0019, 0.0007, LUME)


@model("vr")
def watch_minute_hand(m) -> None:
    _hand(m, 0.0128, 0.0014, 0.0012, "#ffb45e")
    m.cyl(0.0011, 0.0008, (0, 0, 0.0013), "OF_metal", "#dfe3ea", axis="z", bevel=0.0002, seg=16)
