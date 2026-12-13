"""Modèles de la rue faits main (Blender), exportés dans assets/models/street/.

À exécuter dans Blender après street_kit.py :
    exec(open(r"<repo>/art/blender/street_kit.py", encoding="utf-8").read())
    exec(open(r"<repo>/art/blender/street_models.py", encoding="utf-8").read())
    build_all()

Chaque fonction `make_<id>()` construit le modèle dans sa propre collection et
renvoie ses objets ; `build_all()` les exporte tous. Face avant vers -Y.
"""

from __future__ import annotations

import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

# Palette commune (couleurs linéaires).
DARK_METAL = mat("StreetDarkMetal", hexc("2b2d33"), 0.45, 0.8)
STEEL = mat("StreetSteel", hexc("9aa0a8"), 0.35, 0.9)
CHROME = mat("StreetChrome", hexc("d8dde3"), 0.12, 1.0)
RUBBER = mat("StreetRubber", hexc("1b1b1d"), 0.85)
GLASS = mat("StreetGlass", hexc("9fc3d6"), 0.05, 0.0, alpha=0.35)
DARK_GLASS = mat("StreetDarkGlass", hexc("1d2630"), 0.08, 0.3)
CONCRETE = mat("StreetConcrete", hexc("a7a39b"), 0.85)
WHITE_PAINT = mat("StreetWhitePaint", hexc("eeeeea"), 0.55)
BARK = mat("StreetBark", hexc("4a3a2c"), 0.9)
LEAVES = mat("StreetLeaves", hexc("3f7d34"), 0.8)
LEAVES_DARK = mat("StreetLeavesDark", hexc("2e6129"), 0.85)
ORANGE = mat("StreetOrange", hexc("f26b1d"), 0.5)
YELLOW = mat("StreetYellow", hexc("f2c12e"), 0.5)
RED_LIGHT = mat("StreetRedLight", hexc("ff2a1a"), 0.3, emit=4.0)
AMBER_LIGHT = mat("StreetAmberLight", hexc("ffb21a"), 0.3)
GREEN_LIGHT = mat("StreetGreenLight", hexc("1aff6a"), 0.3, emit=3.0)
HEADLIGHT = mat("StreetHeadlight", hexc("fff6d8"), 0.1, emit=1.5)
TAILLIGHT = mat("StreetTaillight", hexc("c3101a"), 0.2, emit=1.2)
POSTER = mat("StreetPoster", hexc("f4f1e8"), 0.6, emit=0.6)
FIRE = mat("StreetFire", hexc("ff7a1a"), 0.5, emit=8.0)
WATER = mat("StreetWater", hexc("4aa3c8"), 0.05, 0.1, alpha=0.75)
BRONZE = mat("StreetBronze", hexc("8a6a3a"), 0.35, 0.9)
PIGEON_GREY = mat("StreetPigeon", hexc("8d929b"), 0.8)
PIGEON_NECK = mat("StreetPigeonNeck", hexc("4f7a6e"), 0.5, 0.3)
MEAT = mat("StreetMeat", hexc("9a5a2a"), 0.7)
WOOD = mat("StreetWood", hexc("9c6b3f"), 0.7)
COUNTER_TOP = mat("StreetCounterTop", hexc("d9d4c7"), 0.3)
SOLAR = mat("StreetSolarCell", hexc("1a2a52"), 0.15, 0.6)
# Pièces teintées par le jeu (carrosserie, enseigne...).
PAINT = mat("Paint", hexc("6d28d9"), 0.25, 0.2)


def _coll(name: str) -> bpy.types.Collection:
    coll = bpy.data.collections.get(name)
    if coll is not None:
        for obj in list(coll.objects):
            bpy.data.objects.remove(obj)
        coll.hide_viewport = False
        return coll
    return collection(name)


def _lumpy(name: str, radius: float, loc, material, coll, seed: int, strength: float = 0.28,
           squash: float = 0.85) -> bpy.types.Object:
    """Boule de feuillage bosselée (icosphère déformée par un bruit)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=radius)
    rng = random.Random(seed)
    offsets = [Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) for _ in range(6)]
    for vert in bm.verts:
        direction = vert.co.normalized()
        bump = sum(math.sin(direction.dot(o) * 5.0 + i) for i, o in enumerate(offsets)) / len(offsets)
        vert.co = direction * radius * (1.0 + strength * bump)
        vert.co.z *= squash
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return link(obj, coll)


def _profile_solid(name: str, profile: list[tuple[float, float]], width: float, material, coll,
                   bevel: float = 0.04) -> bpy.types.Object:
    """Solide extrudé en largeur (axe X) à partir d'un profil (y, z) fermé."""
    bm = bmesh.new()
    half = width * 0.5
    left = [bm.verts.new((-half, y, z)) for y, z in profile]
    right = [bm.verts.new((half, y, z)) for y, z in profile]
    bm.faces.new(list(reversed(left)))
    bm.faces.new(right)
    count = len(profile)
    for i in range(count):
        j = (i + 1) % count
        bm.faces.new((left[i], left[j], right[j], right[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(material)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
        obj.modifiers.new("Weighted", "WEIGHTED_NORMAL")
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return link(obj, coll)


# --- Végétation -------------------------------------------------------------------

def make_tree() -> list:
    coll = _coll("tree")
    objs = [cyl("TreeTrunk", 0.18, 2.6, (0, 0, 1.3), BARK, coll, 12, radius_top=0.11)]
    for angle, tilt, length in [(20, 35, 1.3), (150, 40, 1.1), (260, 30, 1.2)]:
        branch = cyl("TreeBranch", 0.07, length, (0, 0, 0), BARK, coll, 8, radius_top=0.03)
        direction = Matrix.Rotation(math.radians(angle), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X")
        branch.matrix_world = Matrix.Translation((0, 0, 2.2)) @ direction @ Matrix.Translation((0, 0, length * 0.5))
        objs.append(branch)
    clusters = [((0, 0, 3.7), 1.5, LEAVES), ((0.8, 0.3, 3.3), 1.05, LEAVES_DARK), ((-0.75, -0.35, 3.35), 1.1, LEAVES),
                ((0.1, -0.85, 3.5), 0.95, LEAVES_DARK), ((-0.2, 0.8, 3.95), 1.0, LEAVES), ((0.3, 0.1, 4.5), 0.9, LEAVES_DARK)]
    for index, (loc, radius, material) in enumerate(clusters):
        objs.append(_lumpy(f"TreeLeaves{index}", radius, loc, material, coll, index * 7 + 3))
    return objs


def make_bush() -> list:
    coll = _coll("bush")
    objs = []
    for index, (loc, radius, material) in enumerate([((0, 0, 0.45), 0.55, LEAVES), ((0.45, 0.1, 0.35), 0.42, LEAVES_DARK),
                                                     ((-0.42, -0.08, 0.36), 0.44, LEAVES), ((0.05, 0.32, 0.4), 0.38, LEAVES_DARK)]):
        objs.append(_lumpy(f"Bush{index}", radius, loc, material, coll, index * 11 + 5, 0.3, 0.8))
    return objs


# --- Mobilier urbain ----------------------------------------------------------------

def make_cone() -> list:
    coll = _coll("cone")
    objs = [box("ConeBase", (0.42, 0.42, 0.04), (0, 0, 0.02), ORANGE, coll, 0.01),
            cyl("ConeBody", 0.16, 0.66, (0, 0, 0.37), ORANGE, coll, 20, radius_top=0.035),
            cyl("ConeStripe", 0.122, 0.1, (0, 0, 0.42), WHITE_PAINT, coll, 20, radius_top=0.105, cap=False),
            cyl("ConeStripe2", 0.088, 0.07, (0, 0, 0.6), WHITE_PAINT, coll, 20, radius_top=0.077, cap=False)]
    for stripe in objs[2:]:
        stripe.scale = (1.03, 1.03, 1.0)
    return objs


def make_dumpster() -> list:
    coll = _coll("dumpster")
    green = mat("DumpsterGreen", hexc("2f5d3a"), 0.6, 0.4)
    body = _profile_solid("DumpsterBody", [(-0.55, 0.15), (0.55, 0.15), (0.65, 1.25), (-0.65, 1.25)], 1.9, green, coll, 0.03)
    objs = [body,
            _profile_solid("DumpsterLid", [(-0.68, 1.25), (0.68, 1.25), (0.66, 1.33), (-0.7, 1.36)], 1.94, DARK_METAL, coll, 0.02),
            box("DumpsterRimF", (1.96, 0.06, 0.08), (0, -0.66, 1.2), green, coll, 0.01),
            box("DumpsterRimB", (1.96, 0.06, 0.08), (0, 0.66, 1.2), green, coll, 0.01)]
    for x in (-0.8, 0.8):
        for y in (-0.4, 0.4):
            objs.append(cyl("DumpsterWheel", 0.075, 0.05, (x, y, 0.075), RUBBER, coll, 14, rot=(0, 90, 0)))
            objs.append(box("DumpsterCaster", (0.05, 0.08, 0.1), (x, y, 0.15), DARK_METAL, coll))
    return objs


def make_traffic_light() -> list:
    coll = _coll("traffic_light")
    objs = [cyl("TlPole", 0.06, 3.2, (0, 0, 1.6), DARK_METAL, coll, 14),
            cyl("TlBase", 0.12, 0.25, (0, 0, 0.125), DARK_METAL, coll, 14),
            box("TlHousing", (0.32, 0.26, 0.92), (0, -0.12, 2.9), YELLOW, coll, 0.03),
            box("TlBack", (0.4, 0.03, 1.02), (0, 0.02, 2.9), DARK_METAL, coll, 0.01)]
    for index, (z, light) in enumerate([(3.18, RED_LIGHT), (2.9, AMBER_LIGHT), (2.62, GREEN_LIGHT)]):
        objs.append(cyl(f"TlLens{index}", 0.1, 0.03, (0, -0.26, z), light, coll, 20, rot=(90, 0, 0)))
        visor = cyl(f"TlVisor{index}", 0.12, 0.14, (0, -0.32, z + 0.02), DARK_METAL, coll, 20, rot=(90, 0, 0), cap=False)
        objs.append(visor)
    objs.append(box("TlButton", (0.12, 0.1, 0.2), (0, -0.07, 1.15), YELLOW, coll, 0.02))
    return objs


def make_bus_stop() -> list:
    coll = _coll("bus_stop")
    objs = []
    for x in (-1.6, 1.6):
        objs.append(box("BsPost", (0.08, 0.08, 2.5), (x, 0.55, 1.25), DARK_METAL, coll, 0.01))
        objs.append(box("BsPostF", (0.08, 0.08, 2.5), (x, -0.55, 1.25), DARK_METAL, coll, 0.01))
    objs.append(_profile_solid("BsRoof", [(-0.8, 2.48), (0.8, 2.55), (0.8, 2.62), (-0.8, 2.56)], 3.5, DARK_METAL, coll, 0.01))
    objs.append(box("BsBackGlass", (3.2, 0.02, 2.0), (0, 0.56, 1.25), GLASS, coll))
    objs.append(box("BsSideGlass", (0.02, 1.0, 2.0), (-1.6, 0.05, 1.25), GLASS, coll))
    objs.append(box("BsAd", (1.15, 0.12, 1.85), (1.6, 0.05, 1.2), DARK_METAL, coll, 0.01))
    objs.append(box("BsAdPoster", (1.0, 0.13, 1.6), (1.6, 0.05, 1.22), POSTER, coll))
    objs.append(box("BsSeat", (2.0, 0.35, 0.05), (-0.4, 0.35, 0.48), WOOD, coll, 0.01))
    for x in (-1.2, 0.4):
        objs.append(box("BsSeatLeg", (0.05, 0.3, 0.46), (x, 0.38, 0.23), DARK_METAL, coll))
    objs.append(box("BsSign", (0.5, 0.04, 0.5), (-1.6, -0.62, 2.25), PAINT, coll, 0.01))
    return objs


def make_mailbox() -> list:
    coll = _coll("mailbox")
    yellow = mat("PosteYellow", hexc("f5c400"), 0.45, 0.2)
    objs = [box("MbPost", (0.09, 0.09, 0.9), (0, 0.05, 0.45), DARK_METAL, coll, 0.01),
            box("MbBox", (0.42, 0.34, 0.5), (0, 0, 1.12), yellow, coll, 0.04),
            cyl("MbTop", 0.21, 0.42, (0, 0, 1.37), yellow, coll, 24, rot=(0, 90, 0)),
            box("MbSlot", (0.24, 0.02, 0.035), (0, -0.175, 1.22), DARK_METAL, coll),
            box("MbLabel", (0.26, 0.01, 0.12), (0, -0.172, 1.0), mat("PosteBlue", hexc("1f3b8f"), 0.5), coll)]
    return objs


def make_billboard() -> list:
    coll = _coll("billboard")
    objs = []
    for x in (-1.6, 1.6):
        objs.append(box("BbLeg", (0.2, 0.2, 3.2), (x, 0.15, 1.6), STEEL, coll, 0.02))
    objs.append(box("BbFrame", (5.2, 0.2, 2.7), (0, 0, 4.4), DARK_METAL, coll, 0.03))
    objs.append(box("BbPanel", (4.9, 0.21, 2.4), (0, -0.01, 4.4), POSTER, coll))
    objs.append(box("BbWalk", (5.0, 0.7, 0.05), (0, -0.4, 3.05), STEEL, coll))
    for x in (-1.6, 0, 1.6):
        lamp = box("BbLampArm", (0.04, 0.7, 0.04), (x, -0.45, 5.85), DARK_METAL, coll)
        objs.append(lamp)
        objs.append(box("BbLamp", (0.25, 0.12, 0.08), (x, -0.8, 5.83), HEADLIGHT, coll, 0.01))
    return objs


def make_bin_fire() -> list:
    coll = _coll("bin_fire")
    rusty = mat("BinFireRust", hexc("6b3b22"), 0.9, 0.5)
    objs = [cyl("BfBarrel", 0.3, 0.88, (0, 0, 0.44), rusty, coll, 20, cap=False)]
    for z in (0.2, 0.68):
        objs.append(torus("BfRing", 0.305, 0.015, (0, 0, z), rusty, coll))
    for index, (x, y, h, r) in enumerate([(0, 0, 0.55, 0.16), (0.08, 0.05, 0.4, 0.1), (-0.09, -0.04, 0.45, 0.11)]):
        flame = cyl(f"BfFlame{index}", r, h, (x, y, 0.85 + h * 0.5), FIRE, coll, 10, radius_top=0.0)
        objs.append(flame)
    return objs


def make_pigeon() -> list:
    coll = _coll("pigeon")
    objs = [sphere("PgBody", 0.11, (0, 0.02, 0.13), PIGEON_GREY, coll, 14, 9, (0.8, 1.3, 0.8)),
            sphere("PgHead", 0.055, (0, -0.12, 0.24), PIGEON_GREY, coll, 12, 8),
            sphere("PgNeck", 0.06, (0, -0.08, 0.19), PIGEON_NECK, coll, 12, 8),
            cyl("PgBeak", 0.012, 0.04, (0, -0.18, 0.235), mat("PigeonBeak", hexc("2a2a2a"), 0.6), coll, 8,
                rot=(90, 0, 0), radius_top=0.0),
            box("PgTail", (0.1, 0.14, 0.02), (0, 0.17, 0.13), mat("PigeonTail", hexc("4b4f57"), 0.8), coll, rot=(15, 0, 0))]
    for x in (-0.03, 0.03):
        objs.append(cyl("PgLeg", 0.008, 0.06, (x, 0.0, 0.03), mat("PigeonLeg", hexc("c2554b"), 0.6), coll, 6))
    for x in (-0.045, 0.045):
        objs.append(sphere("PgEye", 0.009, (x, -0.155, 0.255), RUBBER, coll, 6, 4))
    return objs


def make_fountain() -> list:
    coll = _coll("fountain")
    objs = [cyl("FtBasinOuter", 2.0, 0.55, (0, 0, 0.275), CONCRETE, coll, 40, bevel=0.03),
            cyl("FtWater", 1.85, 0.05, (0, 0, 0.47), WATER, coll, 40),
            cyl("FtPillar", 0.25, 1.4, (0, 0, 1.1), CONCRETE, coll, 20, radius_top=0.18, bevel=0.02),
            cyl("FtUpperBowl", 0.85, 0.2, (0, 0, 1.75), CONCRETE, coll, 32, radius_top=1.0, bevel=0.02),
            cyl("FtUpperWater", 0.88, 0.03, (0, 0, 1.86), WATER, coll, 32),
            sphere("FtTop", 0.16, (0, 0, 2.1), BRONZE, coll)]
    # Paroi intérieure creuse simulée par un anneau un peu plus haut.
    objs.append(torus("FtRim", 1.93, 0.1, (0, 0, 0.55), CONCRETE, coll))
    return objs


def make_statue_jm() -> list:
    """Statue de Jean-Michel, Responsable Bonheur Client, levant un mug."""
    coll = _coll("statue_jm")
    objs = [box("SjPlinth", (1.2, 1.2, 1.1), (0, 0, 0.55), CONCRETE, coll, 0.04),
            box("SjPlaque", (0.7, 0.02, 0.25), (0, -0.61, 0.7), BRONZE, coll, 0.01),
            cyl("SjLegs", 0.18, 0.9, (0, 0, 1.55), BRONZE, coll, 16, radius_top=0.2),
            cyl("SjTorso", 0.24, 0.75, (0, 0, 2.35), BRONZE, coll, 18, radius_top=0.27, bevel=0.03),
            sphere("SjHead", 0.16, (0, 0, 2.95), BRONZE, coll),
            cyl("SjArmL", 0.06, 0.65, (-0.32, 0, 2.3), BRONZE, coll, 10, rot=(0, 12, 0)),
            cyl("SjArmR", 0.06, 0.65, (0.42, 0, 2.75), BRONZE, coll, 10, rot=(0, -40, 0)),
            cyl("SjMug", 0.07, 0.14, (0.62, 0, 3.05), BRONZE, coll, 14),
            torus("SjMugHandle", 0.04, 0.012, (0.69, 0, 3.05), BRONZE, coll, rot=(90, 0, 0)),
            box("SjTie", (0.07, 0.02, 0.38), (0, -0.25, 2.45), mat("SjTieGold", hexc("d4a63a"), 0.3, 1.0), coll)]
    return objs


def make_antenna() -> list:
    coll = _coll("antenna")
    objs = [cyl("AnMast", 0.04, 3.0, (0, 0, 1.5), STEEL, coll, 10)]
    for z, width in [(2.0, 1.2), (2.5, 0.95), (2.9, 0.7)]:
        objs.append(cyl("AnBar", 0.015, width, (0, 0, z), STEEL, coll, 6, rot=(0, 90, 0)))
    dish = cyl("AnDish", 0.45, 0.12, (0.0, -0.2, 1.2), WHITE_PAINT, coll, 24, rot=(70, 0, 0), radius_top=0.2)
    objs.append(dish)
    return objs


def make_solar_panel() -> list:
    coll = _coll("solar_panel")
    objs = [box("SpPanel", (1.7, 1.05, 0.04), (0, 0, 0.75), SOLAR, coll, 0.005, rot=(25, 0, 0)),
            box("SpFrame", (1.74, 1.09, 0.03), (0, 0.0, 0.735), STEEL, coll, rot=(25, 0, 0))]
    for x in (-0.75, 0.75):
        objs.append(box("SpLegF", (0.04, 0.04, 0.55), (x, -0.4, 0.28), STEEL, coll))
        objs.append(box("SpLegB", (0.04, 0.04, 1.0), (x, 0.42, 0.5), STEEL, coll))
    return objs


# --- Véhicules -----------------------------------------------------------------------

CAR_PROFILE = [(-2.05, 0.32), (2.05, 0.32), (2.1, 0.62), (2.0, 0.86), (1.25, 0.95), (0.62, 1.42),
               (-0.85, 1.45), (-1.75, 1.02), (-2.1, 0.9)]


def _wheel(name: str, coll, loc, radius: float = 0.33, width: float = 0.24) -> list:
    tire = cyl(f"{name}Tire", radius, width, loc, RUBBER, coll, 28, rot=(0, 90, 0), bevel=0.04)
    rim = cyl(f"{name}Rim", radius * 0.62, width + 0.01, loc, CHROME, coll, 20, rot=(0, 90, 0))
    hub = cyl(f"{name}Hub", radius * 0.18, width + 0.02, loc, DARK_METAL, coll, 12, rot=(0, 90, 0))
    return [tire, rim, hub]


def _car_body(coll, paint) -> list:
    """Caisse d'une citadine : profil extrudé, vitres, phares, pare-chocs.
    Le profil est dessiné le long de Y (avant vers -Y)."""
    profile = [(-y, z) for y, z in CAR_PROFILE]
    body = _profile_solid("CarBody", profile, 1.76, paint, coll, 0.06)
    glass_profile = [(-1.22, 0.97), (-0.62, 1.4), (0.85, 1.43), (1.72, 1.03)]
    objs = [body,
            _profile_solid("CarGlass", glass_profile + [(1.6, 0.97), (-1.15, 0.94)], 1.78, DARK_GLASS, coll, 0.02),
            box("CarBumperF", (1.8, 0.18, 0.22), (0, -2.07, 0.45), DARK_METAL, coll, 0.04),
            box("CarBumperB", (1.8, 0.18, 0.22), (0, 2.07, 0.45), DARK_METAL, coll, 0.04),
            box("CarGrille", (0.9, 0.04, 0.16), (0, -2.1, 0.66), DARK_METAL, coll, 0.01),
            box("CarPlateF", (0.52, 0.02, 0.12), (0, -2.17, 0.45), WHITE_PAINT, coll),
            box("CarPlateB", (0.52, 0.02, 0.12), (0, 2.17, 0.5), WHITE_PAINT, coll)]
    for x in (-0.62, 0.62):
        objs.append(box("CarHeadlight", (0.38, 0.05, 0.14), (x, -2.08, 0.72), HEADLIGHT, coll, 0.02))
        objs.append(box("CarTaillight", (0.3, 0.05, 0.16), (x, 2.03, 0.8), TAILLIGHT, coll, 0.02))
        objs.append(box("CarMirror", (0.16, 0.08, 0.1), (x * 1.55, -0.95, 1.02), paint, coll, 0.02))
    for y in (-1.3, 1.3):
        objs.append(box("CarArch", (1.8, 0.86, 0.12), (0, y, 0.62), RUBBER, coll, 0.04))
    for x in (-0.89, 0.89):
        objs.append(box("CarHandle", (0.02, 0.18, 0.03), (x, -0.1, 0.95), CHROME, coll))
    return objs


def make_car_body() -> list:
    """Caisse de la voiture du joueur (les roues sont un modèle à part, elles
    tournent) : raccourcie à 3,7 m pour tomber sur les roues d'OverfitCar
    (essieux à ±1,2 m)."""
    objs = _car_body(_coll("car_body"), PAINT)
    bpy.context.view_layer.update()
    shrink = Matrix.Scale(0.9, 4, (0, 1, 0))
    for obj in objs:
        obj.matrix_world = shrink @ obj.matrix_world
    return objs


def make_wheel() -> list:
    """Roue centrée sur son axe (OverfitCar la fait tourner autour de son origine)."""
    coll = _coll("wheel")
    return _wheel("Wheel", coll, (0, 0, 0), 0.31, 0.24)


def make_parked_car() -> list:
    coll = _coll("parked_car")
    objs = _car_body(coll, PAINT)
    for x in (-0.82, 0.82):
        for y in (-1.3, 1.3):
            objs += _wheel("ParkedWheel", coll, (x, y, 0.33))
    return objs


def make_scooter() -> list:
    coll = _coll("scooter")
    objs = [box("ScDeck", (0.16, 0.9, 0.05), (0, 0, 0.12), DARK_METAL, coll, 0.015),
            box("ScGrip", (0.15, 0.85, 0.01), (0, 0, 0.15), RUBBER, coll),
            cyl("ScStem", 0.025, 1.05, (0, -0.47, 0.62), STEEL, coll, 10, rot=(-8, 0, 0)),
            cyl("ScBar", 0.02, 0.5, (0, -0.54, 1.13), DARK_METAL, coll, 10, rot=(0, 90, 0)),
            box("ScLight", (0.08, 0.04, 0.05), (0, -0.53, 0.95), HEADLIGHT, coll, 0.01),
            box("ScFender", (0.08, 0.3, 0.03), (0, 0.42, 0.24), PAINT, coll, 0.01)]
    objs += _wheel("ScFront", coll, (0, -0.46, 0.1), 0.1, 0.05)
    objs += _wheel("ScBack", coll, (0, 0.42, 0.1), 0.1, 0.05)
    return objs


def make_shopping_cart() -> list:
    coll = _coll("shopping_cart")
    objs = []
    top = 0.95
    corners = [(-0.28, -0.45), (0.28, -0.45), (0.3, 0.42), (-0.3, 0.42)]
    for z in (0.45, top):
        ring = [(x, y, z) for x, y in corners] + [(corners[0][0], corners[0][1], z)]
        objs.append(tube("CartRim", ring, 0.012, CHROME, coll))
    for x, y in corners:
        objs.append(tube("CartPost", [(x, y, 0.45), (x, y, top)], 0.01, CHROME, coll))
    for i in range(1, 6):
        y = -0.45 + i * 0.145
        objs.append(tube("CartWire", [(-0.29, y, 0.45), (-0.29, y, top)], 0.005, CHROME, coll))
        objs.append(tube("CartWire", [(0.29, y, 0.45), (0.29, y, top)], 0.005, CHROME, coll))
    objs.append(tube("CartHandle", [(-0.3, 0.55, 1.05), (0.3, 0.55, 1.05)], 0.018, PAINT, coll))
    objs.append(tube("CartArm", [(-0.3, 0.42, top), (-0.3, 0.55, 1.05)], 0.012, CHROME, coll))
    objs.append(tube("CartArm", [(0.3, 0.42, top), (0.3, 0.55, 1.05)], 0.012, CHROME, coll))
    objs.append(box("CartBase", (0.5, 0.75, 0.03), (0, 0, 0.2), CHROME, coll))
    for x in (-0.22, 0.22):
        objs.append(tube("CartLeg", [(x, -0.35, 0.45), (x, -0.35, 0.08)], 0.012, CHROME, coll))
        objs.append(tube("CartLeg", [(x, 0.38, 0.45), (x, 0.38, 0.08)], 0.012, CHROME, coll))
        for y in (-0.35, 0.38):
            objs += _wheel("CartWheel", coll, (x, y, 0.06), 0.06, 0.03)
    return objs


def make_food_truck() -> list:
    coll = _coll("food_truck")
    body = _profile_solid("FtBody", [(-2.6, 0.45), (2.6, 0.45), (2.6, 2.75), (-1.4, 2.75), (-1.9, 2.1),
                                     (-2.6, 1.75)], 2.2, WHITE_PAINT, coll, 0.06)
    objs = [body,
            box("FtStripe", (2.22, 4.4, 0.35), (0, 0.4, 1.0), PAINT, coll, 0.01),
            _profile_solid("FtWindshield", [(-2.45, 1.75), (-1.95, 2.05), (-1.55, 2.6), (-2.0, 2.1)], 2.0,
                           DARK_GLASS, coll, 0.0),
            box("FtCounterHole", (0.05, 2.2, 0.95), (1.11, 0.6, 1.75), DARK_GLASS, coll),
            box("FtCounter", (0.35, 2.3, 0.06), (1.25, 0.6, 1.25), STEEL, coll, 0.01),
            box("FtAwning", (0.9, 2.5, 0.05), (1.5, 0.6, 2.45), PAINT, coll, 0.01, rot=(0, 18, 0)),
            box("FtBumper", (2.25, 0.15, 0.25), (0, -2.65, 0.55), DARK_METAL, coll, 0.03),
            box("FtSign", (0.08, 2.0, 0.5), (0, 0.6, 3.05), PAINT, coll, 0.02)]
    for x in (-0.95, 0.95):
        objs.append(box("FtHeadlight", (0.35, 0.05, 0.2), (x * 0.75, -2.62, 0.95), HEADLIGHT, coll, 0.02))
        for y in (-1.6, 1.5):
            objs += _wheel("FtWheel", coll, (x, y, 0.42), 0.42, 0.3)
    return objs


def make_crosswalk() -> list:
    coll = _coll("crosswalk")
    paint = mat("CrosswalkPaint", hexc("f1f1ec"), 0.7)
    return [box(f"CwStripe{i}", (0.6, 5.0, 0.012), (-3.0 + i * 1.2, 0, 0.006), paint, coll) for i in range(6)]


# --- Boutiques -------------------------------------------------------------------------

def make_counter() -> list:
    coll = _coll("counter")
    front = mat("CounterFront", hexc("3b3f4a"), 0.5, 0.2)
    return [box("CtBody", (2.2, 0.6, 1.0), (0, 0, 0.5), front, coll, 0.02),
            box("CtTop", (2.3, 0.7, 0.05), (0, 0, 1.025), COUNTER_TOP, coll, 0.01),
            box("CtKick", (2.15, 0.05, 0.1), (0, -0.29, 0.05), DARK_METAL, coll),
            box("CtStripe", (2.21, 0.01, 0.06), (0, -0.305, 0.85), PAINT, coll)]


def make_shelf_goods() -> list:
    coll = _coll("shelf_goods")
    objs = [box("SgBack", (1.8, 0.04, 2.0), (0, 0.23, 1.0), STEEL, coll),
            box("SgSideL", (0.04, 0.5, 2.0), (-0.9, 0, 1.0), STEEL, coll),
            box("SgSideR", (0.04, 0.5, 2.0), (0.9, 0, 1.0), STEEL, coll)]
    rng = random.Random(42)
    colors = [hexc(c) for c in ("e63946", "f1c40f", "2a9d8f", "457b9d", "f4a261", "8e44ad", "ecf0f1")]
    goods = [mat(f"Goods{i}", c, 0.5) for i, c in enumerate(colors)]
    for level, z in enumerate((0.1, 0.55, 1.0, 1.45, 1.9)):
        objs.append(box("SgShelf", (1.78, 0.46, 0.03), (0, 0, z), STEEL, coll))
        if z > 1.8:
            continue
        x = -0.8
        while x < 0.75:
            w = rng.uniform(0.08, 0.2)
            h = rng.uniform(0.15, 0.32)
            objs.append(box("SgItem", (w, rng.uniform(0.15, 0.3), h), (x + w * 0.5, rng.uniform(-0.08, 0.05), z + 0.015 + h * 0.5),
                            rng.choice(goods), coll, 0.005))
            x += w + 0.02
    return objs


def make_kebab_spit() -> list:
    coll = _coll("kebab_spit")
    heater = mat("KebabHeater", hexc("ff4a1a"), 0.4, emit=3.0)
    return [box("KsBase", (0.5, 0.5, 0.12), (0, 0, 0.06), STEEL, coll, 0.01),
            cyl("KsRod", 0.015, 1.0, (0, 0, 0.6), CHROME, coll, 8),
            cyl("KsMeat", 0.17, 0.62, (0, 0, 0.5), MEAT, coll, 18, radius_top=0.11, bevel=0.03),
            box("KsHeater", (0.4, 0.06, 0.75), (0, 0.3, 0.55), STEEL, coll, 0.01),
            box("KsGlow", (0.32, 0.01, 0.62), (0, 0.265, 0.55), heater, coll)]


# --- Façades -----------------------------------------------------------------------------
# Éléments posés dans les ouvertures des murs par BuildingBuilder. Origine : bas
# de l'ouverture, au centre, sur la face extérieure du mur ; l'extérieur est vers -Y.

FRAME = mat("FacadeFrame", hexc("e8e6e1"), 0.35, 0.1)
ALU = mat("FacadeAlu", hexc("3b3e44"), 0.3, 0.8)
WINDOW_GLASS = mat("FacadeWindowGlass", hexc("1c2833"), 0.04, 0.6)
SHOP_GLASS = mat("FacadeShopGlass", hexc("b9d4e0"), 0.03, 0.0, alpha=0.18)
SILL = mat("FacadeSill", hexc("b8b2a7"), 0.8)
CURTAIN = mat("FacadeCurtain", hexc("d9cbb3"), 0.9)


def make_window() -> list:
    """Fenêtre d'étage 1,2 x 1,5 m : dormant, deux battants, vitrage sombre qui
    reflète le ciel, appui en pierre, rideau entrouvert derrière."""
    coll = _coll("window")
    w, h, t = 1.2, 1.5, 0.07
    objs = [box("WinFrameL", (t, 0.12, h), (-w / 2 + t / 2, 0.1, h / 2), FRAME, coll, 0.008),
            box("WinFrameR", (t, 0.12, h), (w / 2 - t / 2, 0.1, h / 2), FRAME, coll, 0.008),
            box("WinFrameT", (w, 0.12, t), (0, 0.1, h - t / 2), FRAME, coll, 0.008),
            box("WinFrameB", (w, 0.12, t), (0, 0.1, t / 2), FRAME, coll, 0.008),
            box("WinMullion", (0.06, 0.1, h - 2 * t), (0, 0.09, h / 2), FRAME, coll, 0.006),
            box("WinGlass", (w - 2 * t, 0.012, h - 2 * t), (0, 0.12, h / 2), WINDOW_GLASS, coll),
            box("WinSill", (w + 0.16, 0.26, 0.06), (0, -0.02, -0.03), SILL, coll, 0.01),
            box("WinCurtain", (0.42, 0.03, h - 0.2), (-0.32, 0.22, h / 2), CURTAIN, coll),
            box("WinLintel", (w + 0.1, 0.04, 0.16), (0, -0.01, h + 0.08), SILL, coll, 0.005)]
    return objs


def make_storefront() -> list:
    """Travée de vitrine 1,5 x 2,6 m : profilés alu et grande vitre claire."""
    coll = _coll("storefront")
    w, h, t = 1.5, 2.6, 0.06
    objs = [box("SfPostL", (t, 0.14, h), (-w / 2 + t / 2, 0.08, h / 2), ALU, coll, 0.005),
            box("SfPostR", (t, 0.14, h), (w / 2 - t / 2, 0.08, h / 2), ALU, coll, 0.005),
            box("SfTop", (w, 0.14, t), (0, 0.08, h - t / 2), ALU, coll, 0.005),
            box("SfTransom", (w, 0.12, 0.05), (0, 0.08, 2.05), ALU, coll, 0.005),
            box("SfBase", (w, 0.16, 0.35), (0, 0.08, 0.175), ALU, coll, 0.01),
            box("SfGlass", (w - 2 * t, 0.012, h - 0.4), (0, 0.1, 0.35 + (h - 0.4) / 2), SHOP_GLASS, coll)]
    return objs


def make_door_frame() -> list:
    """Encadrement de porte d'entrée 1,6 x 2,5 m avec seuil et petite marquise.
    La baie reste ouverte (portes automatiques) ou le jeu y pose un vantail fermé."""
    coll = _coll("door_frame")
    w, h, t = 1.6, 2.5, 0.09
    return [box("DfJambL", (t, 0.2, h), (-w / 2 + t / 2, 0.05, h / 2), ALU, coll, 0.008),
            box("DfJambR", (t, 0.2, h), (w / 2 - t / 2, 0.05, h / 2), ALU, coll, 0.008),
            box("DfHead", (w, 0.2, 0.12), (0, 0.05, h - 0.06), ALU, coll, 0.008),
            box("DfSill", (w + 0.2, 0.5, 0.03), (0, 0.0, 0.015), SILL, coll, 0.005),
            box("DfCanopy", (w + 0.8, 0.9, 0.06), (0, -0.42, h + 0.25), ALU, coll, 0.01)]


def make_awning() -> list:
    """Module de store banne d'un mètre (toile teintée par le jeu)."""
    coll = _coll("awning")
    cloth = _profile_solid("AwCloth", [(0.0, 0.0), (0.0, 0.05), (-1.3, -0.42), (-1.3, -0.47)], 1.0, PAINT, coll, 0.0)
    valance = box("AwValance", (1.0, 0.02, 0.22), (0, -1.3, -0.56), PAINT, coll)
    arm = box("AwArm", (0.03, 1.32, 0.03), (0.47, -0.66, -0.25), ALU, coll, rot=(-19, 0, 0))
    return [cloth, valance, arm]


def make_cornice() -> list:
    """Module de corniche d'un mètre posé en haut des façades."""
    coll = _coll("cornice")
    stone = mat("FacadeCornice", hexc("cfc8bb"), 0.8)
    return [_profile_solid("CoProfile", [(0.0, 0.0), (-0.12, 0.0), (-0.12, 0.08), (-0.22, 0.14), (-0.22, 0.24),
                                         (0.0, 0.24)], 1.0, stone, coll, 0.0)]


# --- Export ----------------------------------------------------------------------------

MAKERS = {
    "tree": make_tree, "bush": make_bush, "cone": make_cone, "dumpster": make_dumpster,
    "traffic_light": make_traffic_light, "bus_stop": make_bus_stop, "mailbox": make_mailbox,
    "billboard": make_billboard, "bin_fire": make_bin_fire, "pigeon": make_pigeon, "fountain": make_fountain,
    "statue_jm": make_statue_jm, "antenna": make_antenna, "solar_panel": make_solar_panel,
    "car_body": make_car_body, "wheel": make_wheel, "parked_car": make_parked_car, "scooter": make_scooter,
    "shopping_cart": make_shopping_cart, "food_truck": make_food_truck, "crosswalk": make_crosswalk,
    "counter": make_counter, "shelf_goods": make_shelf_goods, "kebab_spit": make_kebab_spit,
    "window": make_window, "storefront": make_storefront, "door_frame": make_door_frame,
    "awning": make_awning, "cornice": make_cornice,
}

# Pièces à fusionner par matériau : moins de nœuds et d'appels de dessin dans le jeu.
# Les pièces « Paint » restent à part (une seule surface, teintable en MultiMesh).


def merge_by_material(objects: list, name: str) -> list:
    groups: dict[str, list] = {}
    for obj in objects:
        key = obj.data.materials[0].name if obj.data.materials else "none"
        groups.setdefault(key, []).append(obj)
    merged = []
    for key, group in groups.items():
        merged.append(join(group, f"{name}_{key}"))
    # Origine du modèle au sol, au centre : transformations appliquées.
    bpy.ops.object.select_all(action="DESELECT")
    for obj in merged:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = merged[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return merged


def build(model_id: str) -> str:
    objects = MAKERS[model_id]()
    objects = merge_by_material(objects, model_id)
    return export(objects, model_id)


def build_all() -> list[str]:
    return [build(model_id) for model_id in MAKERS]
