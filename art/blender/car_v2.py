"""Voiture de la rue, deuxième version : une citadine aux formes douces.

Caisse en lofts de sections arrondies (superellipses) lissés par subdivision,
passages de roues découpés, vitrage teinté avec montants et pavillon peints,
optiques arrondies, pare-chocs, rétroviseurs. Remplace les caisses en profil
extrudé qui faisaient des blocs aux arêtes dures.

Lancement (CI, workflow assets) :
    blender --background --factory-startup --python art/blender/car_v2.py
Produit art/_out/models/street/car_body.glb (caisse seule de 3,7 m, roues à
part, essieux à ±1,2 m) et parked_car.glb (4,1 m avec ses roues, ±1,3 m).
Repère Blender : avant vers -Y, haut Z ; matériaux nommés comme les anciens
modèles (« Paint » prend la teinte du jeu).
"""

from __future__ import annotations

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[2] / "art" / "_out" / "models" / "street"


# --- Scène et matériaux ------------------------------------------------------------

def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


_materials: dict[str, bpy.types.Material] = {}


def mat(name: str, color: str, rough: float, metal: float = 0.0, emit: float = 0.0) -> bpy.types.Material:
    if name in _materials:
        return _materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    rgb = tuple(int(color[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    lin = tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb)
    bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*lin, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    _materials[name] = m
    return m


def materials() -> dict[str, bpy.types.Material]:
    return {
        "paint": mat("Paint", "6d28d9", 0.25, 0.2),
        "glass": mat("StreetDarkGlass", "141b24", 0.06, 0.3),
        "black": mat("StreetDarkMetal", "1e2024", 0.5, 0.3),
        "rubber": mat("StreetRubber", "151517", 0.85),
        "chrome": mat("StreetChrome", "d8dde3", 0.12, 1.0),
        "head": mat("StreetHeadlight", "fff6d8", 0.1, emit=1.5),
        "tail": mat("StreetTaillight", "c3101a", 0.2, emit=1.2),
        "plate": mat("StreetWhitePaint", "eeeeea", 0.55),
    }


def link(obj: bpy.types.Object) -> bpy.types.Object:
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_object(name: str, verts: list, faces: list, material) -> bpy.types.Object:
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    obj = link(bpy.data.objects.new(name, data))
    obj.data.materials.append(material)
    return obj


def smooth(obj: bpy.types.Object, levels: int = 2) -> None:
    for poly in obj.data.polygons:
        poly.use_smooth = True
    mod = obj.modifiers.new("Subdiv", "SUBSURF")
    mod.levels = levels
    mod.render_levels = levels


def apply_all(obj: bpy.types.Object) -> None:
    bpy.context.view_layer.objects.active = obj
    for mod in list(obj.modifiers):
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)


# --- Lofts ---------------------------------------------------------------------------

def superellipse(a: float, b: float, n: float, count: int, z_center: float, lower_flat: bool = False) -> list:
    """Points d'une section arrondie (x, z) dans le sens trigonométrique."""
    points = []
    for i in range(count):
        t = 2.0 * math.pi * i / count
        c, s = math.cos(t), math.sin(t)
        x = a * math.copysign(abs(c) ** (2.0 / n), c)
        z = b * math.copysign(abs(s) ** (2.0 / n), s)
        if lower_flat and z < 0.0:
            z *= 0.55
        points.append((x, z + z_center))
    return points


def loft(name: str, stations: list, material, ring: int = 24) -> bpy.types.Object:
    """stations : (y, demi-largeur, demi-hauteur, z du centre, exposant)."""
    verts, faces = [], []
    for y, a, b, zc, n in stations:
        for x, z in superellipse(a, b, n, ring, zc):
            verts.append((x, y, z))
    rings = len(stations)
    for r in range(rings - 1):
        for i in range(ring):
            j = (i + 1) % ring
            faces.append((r * ring + i, r * ring + j, (r + 1) * ring + j, (r + 1) * ring + i))
    # Bouchons : un sommet au centre de chaque bout.
    for r, flip in ((0, True), (rings - 1, False)):
        y, _, _, zc, _ = stations[r]
        center = len(verts)
        verts.append((0.0, y, zc))
        for i in range(ring):
            j = (i + 1) % ring
            face = (center, r * ring + j, r * ring + i)
            faces.append(face if flip else face[::-1])
    obj = mesh_object(name, verts, faces, material)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def box(name: str, size, loc, material, bevel: float = 0.0, rot=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=[math.radians(r) for r in rot])
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        for poly in obj.data.polygons:
            poly.use_smooth = True
    return obj


def cylinder(name: str, radius: float, depth: float, loc, material, rot=(0.0, 90.0, 0.0), vertices: int = 32) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=loc,
                                        rotation=[math.radians(r) for r in rot], vertices=vertices)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def sphere(name: str, scale, loc, material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, location=loc, segments=24, ring_count=12)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


# --- Voiture ---------------------------------------------------------------------------

def car(length: float, axle: float, with_wheels: bool) -> list:
    m = materials()
    half = length * 0.5
    k = length / 4.1
    objs = []
    # Bas de caisse : capot bas devant, ceinture qui remonte vers l'arrière.
    lower = [
        (-half, 0.66, 0.22, 0.56, 3.2),
        (-half + 0.08, 0.82, 0.27, 0.6, 3.6),
        (-half + 0.35 * k, 0.88, 0.31, 0.64, 4.0),
        (-1.05 * k, 0.9, 0.33, 0.66, 4.4),
        (0.0, 0.9, 0.35, 0.67, 4.4),
        (1.25 * k, 0.9, 0.35, 0.68, 4.4),
        (half - 0.3 * k, 0.88, 0.34, 0.68, 4.0),
        (half - 0.07, 0.8, 0.3, 0.68, 3.6),
        (half, 0.64, 0.22, 0.66, 3.2),
    ]
    body = loft("CarBody", lower, m["paint"])
    smooth(body, 2)
    apply_all(body)
    # Passages de roues.
    for y in (-axle, axle):
        cutter = cylinder("ArchCut", 0.4, 2.2, (0.0, y, 0.33), m["black"])
        mod = body.modifiers.new("Arch", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = cutter
        mod.solver = "EXACT"
        apply_all(body)
        bpy.data.objects.remove(cutter)
        objs.append(cylinder("ArchLiner", 0.385, 1.62, (0.0, y, 0.36), m["rubber"]))
    objs.append(body)
    # Vitrage : pare-brise incliné, pavillon, lunette arrière.
    belt = 0.98
    cabin = [
        (-1.02 * k, 0.8, 0.04, belt, 3.0),
        (-0.62 * k, 0.76, 0.22, belt + 0.2, 3.0),
        (-0.28 * k, 0.72, 0.24, belt + 0.23, 3.2),
        (0.6 * k, 0.72, 0.24, belt + 0.23, 3.2),
        (1.25 * k, 0.74, 0.2, belt + 0.19, 3.0),
        (1.72 * k, 0.8, 0.04, belt, 3.0),
    ]
    glass = loft("CarGlass", cabin, m["glass"])
    smooth(glass, 2)
    objs.append(glass)
    # Pavillon peint posé sur le vitrage.
    roof = [
        (-0.36 * k, 0.6, 0.035, belt + 0.455, 4.0),
        (-0.2 * k, 0.68, 0.04, belt + 0.465, 4.0),
        (0.75 * k, 0.68, 0.04, belt + 0.465, 4.0),
        (1.05 * k, 0.62, 0.035, belt + 0.44, 4.0),
    ]
    top = loft("CarRoof", roof, m["paint"], ring=20)
    smooth(top, 1)
    objs.append(top)
    # Montants peints (A, B, C) de chaque côté.
    for side in (-1.0, 1.0):
        objs.append(box("PillarA", (0.06, 0.07, 0.56), (side * 0.71, -0.66 * k, belt + 0.22), m["paint"], 0.02, rot=(-48.0, 0.0, side * -4.0)))
        objs.append(box("PillarB", (0.06, 0.1, 0.46), (side * 0.735, 0.2 * k, belt + 0.22), m["paint"], 0.02))
        objs.append(box("PillarC", (0.06, 0.22, 0.48), (side * 0.72, 1.33 * k, belt + 0.2), m["paint"], 0.02, rot=(38.0, 0.0, 0.0)))
        # Rétroviseur, poignées.
        objs.append(sphere("Mirror", (0.07, 0.11, 0.06), (side * 0.95, -0.95 * k, belt + 0.04), m["paint"]))
        objs.append(box("Handle", (0.02, 0.16, 0.025), (side * 0.9, -0.1 * k, belt - 0.06), m["chrome"], 0.008))
        objs.append(box("Handle", (0.02, 0.16, 0.025), (side * 0.9, 0.82 * k, belt - 0.06), m["chrome"], 0.008))
        # Optiques.
        objs.append(sphere("Headlight", (0.2, 0.06, 0.07), (side * 0.58, -half + 0.08, 0.78), m["head"]))
        objs.append(sphere("Taillight", (0.17, 0.05, 0.08), (side * 0.66, half - 0.06, 0.84), m["tail"]))
    # Pare-chocs, calandre, plaques.
    objs.append(box("BumperF", (1.74, 0.2, 0.2), (0.0, -half + 0.02, 0.42), m["black"], 0.07))
    objs.append(box("BumperB", (1.74, 0.2, 0.2), (0.0, half - 0.02, 0.44), m["black"], 0.07))
    objs.append(box("Grille", (0.86, 0.05, 0.13), (0.0, -half + 0.03, 0.65), m["black"], 0.03))
    objs.append(box("PlateF", (0.52, 0.02, 0.12), (0.0, -half - 0.08, 0.42), m["plate"]))
    objs.append(box("PlateB", (0.52, 0.02, 0.12), (0.0, half + 0.08, 0.48), m["plate"]))
    if with_wheels:
        for x in (-0.82, 0.82):
            for y in (-axle, axle):
                objs += wheel(m, (x, y, 0.33))
    return objs


def wheel(m: dict, loc) -> list:
    tire = cylinder("Tire", 0.33, 0.23, loc, m["rubber"], vertices=40)
    bev = tire.modifiers.new("Bevel", "BEVEL")
    bev.width = 0.05
    bev.segments = 3
    rim = cylinder("Rim", 0.2, 0.24, loc, m["chrome"], vertices=32)
    hub = cylinder("Hub", 0.06, 0.25, loc, m["black"], vertices=16)
    return [tire, rim, hub]


def export(objs: list, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="EXPORT")
    print(f"export {name}")


def preview(name: str) -> None:
    """Rendu Workbench de contrôle (trois quarts avant), sans GPU."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.light = "STUDIO"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 560
    cam_data = bpy.data.cameras.new("Cam")
    cam = link(bpy.data.objects.new("Cam", cam_data))
    cam.location = (4.6, -5.2, 2.3)
    direction = Vector((0.0, 0.0, 0.7)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    out = OUT.parent.parent / "preview"
    out.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(out / f"{name}.png")
    bpy.ops.render.render(write_still=True)


def main() -> None:
    reset()
    export(car(3.7, 1.2, False), "car_body")
    reset()
    _materials.clear()
    export(car(4.1, 1.3, True), "parked_car")
    preview("parked_car")


main()
