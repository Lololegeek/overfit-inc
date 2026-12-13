"""Modules de façade de la rue, tirés du kit Poly Haven « Modular Urban
Apartments Facade » (CC0), plus deux devantures de boutique faites ici.

À lancer dans Blender après street_kit.py :
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\street_kit.py").read())
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\facade_kit.py").read())

Chaque module fait 3 m de large et un étage (3 m) de haut, centré en X, posé
sur Z = 0, la façade dans le plan Y = 0 et tournée vers -Y (vers +Z dans Godot).
Le crépi (« Plaster ») est remplacé dans le jeu par la matière de façade du
bâtiment (brique, enduit...) ; les menuiseries gardent leurs textures ; les
pièces « Paint » prennent la couleur de la boutique.
"""

import bpy
from mathutils import Vector

KIT = "modular_urban_apartments_facade"
MODULE = 3.0
FOLDER = "facade"

# module exporté -> (pièce de crépi, pièce de menuiserie ou None)
WALLS = {
    "fk_wall": ("wall_standard_standard_01", None),
    "fk_window_tall": ("wall_window_centered_large_01", "window_centered_large_01"),
    "fk_window": ("wall_window_centered_large_02", "window_centered_large_02"),
    "fk_window_double": ("wall_window_centered_double_02", "window_centered_double_02"),
    "fk_window_small": ("wall_window_centered_small_02", "window_centered_small_02"),
    "fk_door": ("wall_door_centered_large_01", "door_centered_large_01"),
}
# bandeaux et coins : pièce du kit -> module exporté
TRIMS = {
    "fk_plinth": "dado_standard_standard_01",
    "fk_band": "cornice_standard_standard_01",
    "fk_crown": "crown_standard_standard_01",
}
CORNERS = {
    "fk_corner": "wall_pier_corner_01",
    "fk_plinth_corner": "dado_pier_corner_01",
    "fk_band_corner": "cornice_pier_corner_01",
    "fk_crown_corner": "crown_pier_corner_01",
}


def _copy(source: bpy.types.Object, coll) -> bpy.types.Object:
    obj = source.copy()
    obj.data = source.data.copy()
    coll.objects.link(obj)
    return obj


def _row_base(obj: bpy.types.Object) -> float:
    """Bas de la rangée d'exposition du kit où se trouve la pièce."""
    return obj.matrix_world.translation.z


def _place_module(objects: list, anchor: bpy.types.Object) -> None:
    """Recentre une pièce : son module s'étend de origine-3 à origine en X."""
    shift = Vector((-(anchor.matrix_world.translation.x - MODULE * 0.5), -anchor.matrix_world.translation.y,
                    -_row_base(anchor)))
    for obj in objects:
        obj.matrix_world.translation += shift
    bpy.context.view_layer.update()


def _flatten_plaster(obj: bpy.types.Object, plaster: bpy.types.Material) -> None:
    obj.data.materials.clear()
    obj.data.materials.append(plaster)
    mod = obj.modifiers.new("Flat", "DECIMATE")
    mod.decimate_type = "DISSOLVE"
    mod.angle_limit = 0.02


def _opaque_glass(obj: bpy.types.Object, glass: bpy.types.Material) -> None:
    for slot in obj.material_slots:
        if slot.material is not None and "glass" in slot.material.name:
            slot.material = glass


def _export(objects: list, name: str) -> str:
    (OUT / FOLDER).mkdir(parents=True, exist_ok=True)
    bake_transforms(objects)
    return export(objects, f"{FOLDER}/{name}")


def build_kit_modules() -> list[str]:
    coll = collection("facade_kit")
    plaster = mat("Plaster", hexc("#e8e2d6"), rough=0.9)
    # Vitre opaque (rien derrière) mais métallique : elle renvoie le ciel.
    glass = mat("FacadeWindowPane", hexc("#5d6b78"), rough=0.07, metal=0.75)
    # Un second import renomme les objets en « .001 » : on indexe par nom de base.
    source = {o.name.split(".")[0]: o for o in import_polyhaven(KIT, "facade_source") if o.type == "MESH"}
    for obj in source.values():
        obj.hide_set(True)
    shrink_images(list(source.values()), 512)
    report = []
    for name, (wall_name, joinery_name) in WALLS.items():
        wall = _copy(source[wall_name], coll)
        parts = [wall]
        if joinery_name:
            joinery = _copy(source[joinery_name], coll)
            _opaque_glass(joinery, glass)
            parts.append(joinery)
        _place_module(parts, source[wall_name])
        _flatten_plaster(wall, plaster)
        report.append(_export(parts, name))
    for name, piece in TRIMS.items():
        trim = _copy(source[piece], coll)
        _place_module([trim], source[piece])
        report.append(_export([trim], name))
    for name, piece in CORNERS.items():
        corner = _copy(source[piece], coll)
        origin = source[piece].matrix_world.translation
        corner.matrix_world.translation -= Vector((origin.x, origin.y, _row_base(source[piece])))
        bpy.context.view_layer.update()
        if "wall_pier" in piece:
            _flatten_plaster(corner, plaster)
        report.append(_export([corner], name))
    return report


# --- Devantures (faites ici : le kit n'a pas de vitrine de commerce) ---------

FRAME = 0.07
RISER = 0.5
TRANSOM = 2.45
FASCIA = 2.62


def _shop_materials():
    paint = mat("PaintShopfront", hexc("#2f4a3e"), rough=0.45)
    glass = mat("SHOP_GLASS", hexc("#a9c4cc"), rough=0.03, alpha=0.18)
    brass = mat("Brass", hexc("#b08d4a"), rough=0.3, metal=1.0)
    return paint, glass, brass


def _bay(x0: float, x1: float, paint, glass, coll, door: bool = False) -> list:
    """Une travée vitrée de x0 à x1 : soubassement à panneau, glace, imposte."""
    width = x1 - x0
    mid = (x0 + x1) * 0.5
    parts = []
    if not door:
        parts.append(box("Riser", (width, 0.08, RISER), (mid, 0.02, RISER * 0.5), paint, coll, bevel=0.01))
        parts.append(box("RiserPanel", (width - 0.18, 0.03, RISER - 0.18), (mid, -0.03, RISER * 0.5), paint, coll,
                         bevel=0.008))
        parts.append(box("Sill", (width + 0.04, 0.14, 0.05), (mid, -0.02, RISER + 0.025), paint, coll, bevel=0.01))
    bottom = 0.0 if door else RISER + 0.05
    parts.append(box("Glass", (width - FRAME, 0.012, TRANSOM - bottom), (mid, 0.03, (bottom + TRANSOM) * 0.5),
                     glass, coll))
    parts.append(box("Transom", (width, 0.1, 0.08), (mid, 0.0, TRANSOM + 0.04), paint, coll, bevel=0.01))
    parts.append(box("TransomGlass", (width - FRAME, 0.012, FASCIA - TRANSOM - 0.1),
                     (mid, 0.03, (TRANSOM + 0.08 + FASCIA) * 0.5), glass, coll))
    return parts


def _shopfront_shell(paint, coll) -> list:
    """Piliers latéraux, linteau et corniche de la devanture."""
    half = MODULE * 0.5
    parts = []
    for side in (-1, 1):
        x = side * (half - 0.11)
        parts.append(box("Pilaster", (0.22, 0.16, FASCIA), (x, -0.03, FASCIA * 0.5), paint, coll, bevel=0.015))
        parts.append(box("PilasterBase", (0.26, 0.2, 0.18), (x, -0.04, 0.09), paint, coll, bevel=0.01))
        parts.append(box("Console", (0.26, 0.24, 0.3), (x, -0.07, FASCIA + 0.13), paint, coll, bevel=0.02))
    parts.append(box("Fascia", (MODULE, 0.14, 0.36), (0, -0.02, FASCIA + 0.18), paint, coll, bevel=0.012))
    parts.append(box("FasciaCap", (MODULE, 0.26, 0.06), (0, -0.07, FASCIA + 0.39), paint, coll, bevel=0.012))
    return parts


def _mullion(x: float, paint, coll, bottom: float = 0.0) -> bpy.types.Object:
    return box("Mullion", (FRAME, 0.1, TRANSOM - bottom), (x, 0.0, (bottom + TRANSOM) * 0.5), paint, coll,
               bevel=0.008)


def build_shopfronts() -> list[str]:
    coll = collection("shopfronts")
    paint, glass, brass = _shop_materials()
    inner = MODULE * 0.5 - 0.22
    report = []
    # Vitrine : deux glaces séparées par un meneau.
    parts = _shopfront_shell(paint, coll)
    parts += _bay(-inner, 0.0, paint, glass, coll) + _bay(0.0, inner, paint, glass, coll)
    parts.append(_mullion(0.0, paint, coll))
    report.append(_export_shop(parts, "fk_shopfront", paint))
    # Porte : vantail vitré ouvert vers l'intérieur entre deux glaces étroites.
    door_half = 0.55
    parts = _shopfront_shell(paint, coll)
    parts += _bay(-inner, -door_half, paint, glass, coll) + _bay(door_half, inner, paint, glass, coll)
    parts += [_mullion(-door_half, paint, coll), _mullion(door_half, paint, coll)]
    parts.append(box("DoorTransom", (door_half * 2, 0.1, 0.08), (0, 0.0, TRANSOM + 0.04), paint, coll, bevel=0.01))
    parts.append(box("DoorTransomGlass", (door_half * 2 - FRAME, 0.012, FASCIA - TRANSOM - 0.1),
                     (0, 0.03, (TRANSOM + 0.08 + FASCIA) * 0.5), glass, coll))
    leaf = door_half * 2 - 0.06
    hinge = Vector((-door_half + 0.03, 0.06, 0))
    leaf_parts = [
        box("LeafStile", (0.08, 0.05, TRANSOM - 0.02), (leaf - 0.04, 0, (TRANSOM - 0.02) * 0.5), paint, coll),
        box("LeafStileB", (0.08, 0.05, TRANSOM - 0.02), (0.04, 0, (TRANSOM - 0.02) * 0.5), paint, coll),
        box("LeafRail", (leaf, 0.05, 0.22), (leaf * 0.5, 0, 0.11), paint, coll),
        box("LeafTop", (leaf, 0.05, 0.08), (leaf * 0.5, 0, TRANSOM - 0.06), paint, coll),
        box("LeafGlass", (leaf - 0.16, 0.01, TRANSOM - 0.32), (leaf * 0.5, 0, 0.22 + (TRANSOM - 0.32) * 0.5),
            glass, coll),
        cyl("Handle", 0.012, 0.5, (leaf - 0.12, -0.05, 1.05), brass, coll, segments=10),
    ]
    for obj in leaf_parts:
        obj.location += hinge
    pivot = bpy.data.objects.new("LeafPivot", None)
    coll.objects.link(pivot)
    pivot.location = hinge
    for obj in leaf_parts:
        obj.parent = pivot
        obj.matrix_parent_inverse = pivot.matrix_world.inverted()
    pivot.rotation_euler.z = -1.35  # ouverte vers l'intérieur (+Y)
    bpy.context.view_layer.update()
    for obj in leaf_parts:
        world = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = world
    bpy.data.objects.remove(pivot)
    parts += leaf_parts
    report.append(_export_shop(parts, "fk_shopdoor", paint))
    return report


def _export_shop(parts: list, name: str, paint) -> str:
    """Fusionne par matériau : peinture, verre, laiton -> un maillage chacun."""
    groups: dict = {}
    for obj in parts:
        groups.setdefault(obj.active_material.name, []).append(obj)
    merged = [join(objs, f"{name}_{mat_name}") for mat_name, objs in groups.items()]
    return _export(merged, name)


print("\n".join(build_kit_modules() + build_shopfronts()))
