"""Kit Blender de la rue d'Overfit Inc. : imports Poly Haven, modèles faits main, export glb.

À exécuter dans Blender (MCP ou console Python) :
    exec(open(r"<repo>/art/blender/street_kit.py", encoding="utf-8").read())
puis appeler les fonctions, par exemple `build_all()`.

Conventions (docs/ART_DIRECTION.md) : 1 unité = 1 m, origine au sol au centre de
l'emprise, face avant vers -Y (devient +Z dans Godot). Un matériau dont le nom
commence par « Paint » prend la teinte choisie à la pose dans le jeu ; un objet
peint doit rester séparé (une seule surface) pour les rangées en MultiMesh.
"""

from __future__ import annotations

import math
import os
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = Path(r"D:\Code 2\JeuIA")
DOWNLOADS = REPO / "art" / "_downloads" / "models"
OUT = REPO / "assets" / "models" / "street"


# --- Scène ---------------------------------------------------------------------

def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.collections):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def collection(name: str) -> bpy.types.Collection:
    found = bpy.data.collections.get(name)
    if found is None:
        found = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(found)
    return found


def link(obj: bpy.types.Object, coll: bpy.types.Collection) -> bpy.types.Object:
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    coll.objects.link(obj)
    return obj


# --- Matériaux -----------------------------------------------------------------

def mat(name: str, color: tuple, rough: float = 0.6, metal: float = 0.0,
        emit: float = 0.0, alpha: float = 1.0) -> bpy.types.Material:
    material = bpy.data.materials.get(name)
    if material is None:
        material = bpy.data.materials.new(name)
        material.use_nodes = True
    bsdf = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    rgba = (color[0], color[1], color[2], 1.0)
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        material.surface_render_method = "BLENDED"
    material.diffuse_color = rgba
    return material


def hexc(code: str) -> tuple:
    code = code.lstrip("#")
    srgb = [int(code[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


# --- Formes de base --------------------------------------------------------------

def _finish(obj: bpy.types.Object, material: bpy.types.Material | None, coll, bevel: float,
            smooth: bool) -> bpy.types.Object:
    if material is not None:
        obj.data.materials.append(material)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    if smooth:
        for poly in obj.data.polygons:
            poly.use_smooth = True
    if coll is not None:
        link(obj, coll)
    return obj


def box(name: str, size, loc, material=None, coll=None, bevel: float = 0.0, rot=(0, 0, 0)) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = [math.radians(a) for a in rot]
    return _finish(obj, material, coll, bevel, False)


def cyl(name: str, radius: float, depth: float, loc, material=None, coll=None, segments: int = 24,
        rot=(0, 0, 0), radius_top: float | None = None, bevel: float = 0.0, cap: bool = True) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=segments, radius1=radius,
                          radius2=radius if radius_top is None else radius_top, depth=depth)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = [math.radians(a) for a in rot]
    return _finish(obj, material, coll, bevel, True)


def sphere(name: str, radius: float, loc, material=None, coll=None, segments: int = 16, rings: int = 10,
           scale=(1, 1, 1)) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.scale = scale
    return _finish(obj, material, coll, 0.0, True)


def torus(name: str, major: float, minor: float, loc, material=None, coll=None, rot=(0, 0, 0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=32,
                                     minor_segments=10, location=loc, rotation=[math.radians(a) for a in rot])
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, material, coll, 0.0, True)


def tube(name: str, points, radius: float, material=None, coll=None, segments: int = 10) -> bpy.types.Object:
    """Tube le long d'une polyligne (barres, rambardes, caddie)."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = max(1, segments // 4)
    spline = curve.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for index, point in enumerate(points):
        spline.points[index].co = (point[0], point[1], point[2], 1.0)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.scene.collection.objects.link(obj)
    if material is not None:
        obj.data.materials.append(material)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    for poly in obj.data.polygons:
        poly.use_smooth = True
    if coll is not None:
        link(obj, coll)
    return obj


# --- Imports Poly Haven ------------------------------------------------------------

def import_polyhaven(asset_id: str, coll_name: str) -> list[bpy.types.Object]:
    folder = DOWNLOADS / asset_id
    gltf = next(folder.glob("*.gltf"))
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(gltf))
    new = [o for o in bpy.data.objects if o not in before]
    coll = collection(coll_name)
    for obj in new:
        link(obj, coll)
    return new


def bake_transforms(objects: list[bpy.types.Object]) -> list[bpy.types.Object]:
    """Applique toutes les transformations et supprime les vides du glTF."""
    meshes = [o for o in objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        world = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = world
    for obj in objects:
        if obj.type != "MESH":
            bpy.data.objects.remove(obj)
    for obj in meshes:
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return meshes


def bounds(objects: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for obj in objects:
        if obj.type != "MESH":
            continue
        for corner in obj.bound_box:
            world = obj.matrix_world @ Vector(corner)
            lo = Vector(min(a, b) for a, b in zip(lo, world))
            hi = Vector(max(a, b) for a, b in zip(hi, world))
    return lo, hi


def ground_and_center(objects: list[bpy.types.Object]) -> Vector:
    """Pose l'ensemble au sol, centré sur l'origine. Renvoie sa taille."""
    lo, hi = bounds(objects)
    offset = Vector(((lo.x + hi.x) * -0.5, (lo.y + hi.y) * -0.5, -lo.z))
    for obj in objects:
        obj.data.transform(Matrix.Translation(offset))
        obj.data.update()
    return hi - lo


def decimate(objects: list[bpy.types.Object], target_tris: int) -> None:
    total = sum(len(o.data.polygons) for o in objects if o.type == "MESH") * 2
    if total <= target_tris:
        return
    ratio = max(0.02, target_tris / total)
    for obj in objects:
        mod = obj.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = ratio
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)


def triangles(objects: list[bpy.types.Object]) -> int:
    count = 0
    for obj in objects:
        if obj.type == "MESH":
            count += sum(len(p.vertices) - 2 for p in obj.data.polygons)
    return count


# --- Export ----------------------------------------------------------------------

def export(objects: list[bpy.types.Object], name: str, apply_modifiers: bool = True) -> str:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.glb"
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        for owner in obj.users_collection:
            owner.hide_viewport = False
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True,
                              export_apply=apply_modifiers, export_yup=True,
                              export_image_format="JPEG", export_jpeg_quality=88,
                              export_materials="EXPORT", export_cameras=False, export_lights=False)
    return f"{path.name} {triangles(objects)} tris {os.path.getsize(path) // 1024} Ko"


def join(objects: list[bpy.types.Object], name: str) -> bpy.types.Object:
    """Fusionne des objets (modificateurs appliqués) en un seul maillage."""
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        for mod in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    result = bpy.context.active_object
    result.name = name
    return result


# --- Modèles Poly Haven préparés pour le jeu ------------------------------------------

def prepare(asset_id: str, keep: list[str] | None, name: str, scale: float = 1.0, rot_z: float = 0.0,
            max_tris: int = 8000, export_now: bool = True) -> str:
    """Garde les objets voulus d'un pack Poly Haven, les met à l'échelle, les pose
    au sol, réduit les triangles et exporte `assets/models/street/<name>.glb`."""
    coll = bpy.data.collections[asset_id]
    objects = [o for o in coll.objects if o.type == "MESH"]
    if keep is not None:
        for obj in list(objects):
            if obj.name not in keep:
                bpy.data.objects.remove(obj)
        objects = [o for o in coll.objects if o.type == "MESH"]
    lo, hi = bounds(objects)
    center = Vector(((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, lo.z))
    transform = Matrix.Rotation(math.radians(rot_z), 4, "Z") @ Matrix.Scale(scale, 4) @ Matrix.Translation(-center)
    for obj in objects:
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix.Identity(4)
        obj.data.transform(transform)
        obj.data.update()
    ground_and_center(objects)
    decimate(objects, max_tris)
    coll.name = name
    return export(objects, name) if export_now else f"{name} prêt"


def shrink_images(objects: list[bpy.types.Object], max_side: int = 512) -> None:
    """Réduit les textures des objets (les petits décors n'ont pas besoin de 1k)."""
    seen: set[str] = set()
    for obj in objects:
        if obj.type != "MESH":
            continue
        for material in obj.data.materials:
            if material is None or not material.use_nodes:
                continue
            for node in material.node_tree.nodes:
                image = getattr(node, "image", None)
                if node.type != "TEX_IMAGE" or image is None or image.name in seen:
                    continue
                seen.add(image.name)
                width, height = image.size
                if max(width, height) > max_side:
                    factor = max_side / max(width, height)
                    image.scale(max(1, int(width * factor)), max(1, int(height * factor)))


# --- Arbres Poly Haven allégés -----------------------------------------------------------

def leaves_to_cards(obj: bpy.types.Object, leaf_material: str, keep_every: int = 3, grow: float = 1.45,
                    seed: int = 7) -> bpy.types.Object:
    """Remplace chaque feuille (un îlot de faces) par un seul quad qui porte la même
    portion de texture : la feuille garde sa forme grâce à l'alpha. Une feuille sur
    `keep_every` est gardée, agrandie de `grow` pour garder le même feuillage."""
    import numpy as np
    import random as _random
    mesh = obj.data
    leaf_index = next(i for i, m in enumerate(mesh.materials) if m.name.startswith(leaf_material))
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.active
    bm.faces.ensure_lookup_table()
    seen: set[int] = set()
    islands: list[list] = []
    for face in bm.faces:
        if face.material_index != leaf_index or face.index in seen:
            continue
        stack = [face]
        seen.add(face.index)
        island = []
        while stack:
            current = stack.pop()
            island.append(current)
            for edge in current.edges:
                for other in edge.link_faces:
                    if other.index not in seen and other.material_index == leaf_index:
                        seen.add(other.index)
                        stack.append(other)
        islands.append(island)
    rng = _random.Random(seed)
    cards: list[tuple] = []
    for island in islands:
        if rng.randrange(keep_every) != 0:
            continue
        points = []
        uvs = []
        for face in island:
            for loop in face.loops:
                points.append(tuple(loop.vert.co))
                uvs.append(tuple(loop[uv_layer].uv))
        p = np.array(points)
        t = np.array(uvs)
        design = np.c_[t, np.ones(len(t))]
        affine, *_ = np.linalg.lstsq(design, p, rcond=None)
        u0, v0 = t.min(axis=0)
        u1, v1 = t.max(axis=0)
        corners_uv = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        corners = [np.array([u, v, 1.0]) @ affine for u, v in corners_uv]
        center = sum(corners) / 4.0
        corners = [center + (c - center) * grow for c in corners]
        cards.append((corners, corners_uv))
    # Retire l'ancien feuillage puis ajoute les cartes.
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == leaf_index], context="FACES")
    for corners, corners_uv in cards:
        verts = [bm.verts.new(tuple(c)) for c in corners]
        face = bm.faces.new(verts)
        face.material_index = leaf_index
        face.smooth = True
        for loop, uv in zip(face.loops, corners_uv):
            loop[uv_layer].uv = uv
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    return obj


def decimate_material(obj: bpy.types.Object, material_names: list[str], ratio: float) -> None:
    """Réduit seulement les faces des matériaux donnés (tronc, branches)."""
    mesh = obj.data
    indices = {i for i, m in enumerate(mesh.materials) if m.name in material_names}
    group = obj.vertex_groups.new(name="DecimateZone")
    verts = {v for p in mesh.polygons if p.material_index in indices for v in p.vertices}
    group.add(list(verts), 1.0, "REPLACE")
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = ratio
    mod.vertex_group = group.name
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    leftover = obj.vertex_groups.get("DecimateZone")
    if leftover is not None:
        obj.vertex_groups.remove(leftover)


def simplify_pbr(material: bpy.types.Material, roughness: float = 0.6) -> None:
    """Refait un matériau Poly Haven (groupes de nœuds que glTF ne sait pas lire) en
    Principled simple : diffuse, normale, rugosité. Une carte alpha séparée est
    fusionnée dans la diffuse (glTF lit l'alpha dans la couleur de base) et le
    matériau passe en découpe alpha, double face."""
    import numpy as np
    nodes = material.node_tree.nodes
    images = {n.image.name: n.image for n in nodes if n.type == "TEX_IMAGE" and n.image is not None}

    def pick(key: str):
        return next((img for name, img in images.items() if key in name), None)

    diffuse = pick("diff")
    alpha = pick("alpha")
    normal = pick("nor_gl")
    rough = pick("rough")
    if diffuse is not None and alpha is not None:
        width, height = diffuse.size
        if tuple(alpha.size) != (width, height):
            alpha.scale(width, height)
        rgba = np.array(diffuse.pixels[:]).reshape(-1, 4)
        rgba[:, 3] = np.array(alpha.pixels[:]).reshape(-1, 4)[:, 0]
        merged = bpy.data.images.new(diffuse.name.split(".")[0] + "_rgba", width, height, alpha=True)
        merged.pixels = rgba.ravel()
        merged.file_format = "PNG"
        merged.pack()
        diffuse = merged
    for node in list(nodes):
        if node.type != "OUTPUT_MATERIAL":
            nodes.remove(node)
    links = material.node_tree.links
    output = next(n for n in nodes if n.type == "OUTPUT_MATERIAL")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    links.new(bsdf.outputs["BSDF"], output.inputs["Surface"])
    if diffuse is not None:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = diffuse
        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if alpha is not None:
            links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    if normal is not None:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = normal
        normal.colorspace_settings.name = "Non-Color"
        mapper = nodes.new("ShaderNodeNormalMap")
        links.new(tex.outputs["Color"], mapper.inputs["Color"])
        links.new(mapper.outputs["Normal"], bsdf.inputs["Normal"])
    if rough is not None:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = rough
        rough.colorspace_settings.name = "Non-Color"
        links.new(tex.outputs["Color"], bsdf.inputs["Roughness"])
    if alpha is not None:
        material.surface_render_method = "DITHERED"
        material.use_backface_culling = False
