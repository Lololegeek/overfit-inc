"""Personnages de la rue : corps Quaternius (Universal Base Characters, CC0) habillés
ici (t-shirt, pantalon, chaussures), coiffures du même pack et animations de la
Universal Animation Library (CC0). Exporte assets/models/people/<corps>.glb.

Télécharger les deux packs « Standard » sur quaternius.itch.io et les décompresser
dans art/_downloads/quaternius/ubc et art/_downloads/quaternius/ual, puis dans Blender :
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\people_kit.py", encoding="utf-8").read())

Chaque glb contient un squelette, les maillages Body, Shirt, Pants, Shoes, Eyes,
Eyebrows et une coiffure par Hair_* (le jeu n'en montre qu'une), plus les animations.
Les matériaux Shirt, Pants, Shoes et Hair sont recolorés en jeu.
"""

from __future__ import annotations

import os
from pathlib import Path

import bmesh
import bpy

REPO = Path(r"D:\Code 2\JeuIA")
PACKS = REPO / "art" / "_downloads" / "quaternius"
UBC = PACKS / "ubc" / "Universal Base Characters[Standard]"
UAL = PACKS / "ual" / "Universal Animation Library[Standard]" / "Unreal-Godot" / "UAL1_Standard.glb"
HAIR_DIR = UBC / "Hairstyles" / "Rigged to Head Bone" / "glTF (Godot -Unreal)"
OUT = REPO / "assets" / "models" / "people"

# corps -> (fichier, maillage du corps, sourcils, coiffures)
BODIES = {
    "person_male": ("Superhero_Male_FullBody.gltf", "SuperHero_Male", "Eyebrows_Regular",
                    ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Beard"]),
    "person_female": ("Superhero_Female_FullBody.gltf", "Superhero_Female", "Eyebrows_Female",
                      ["Hair_Long", "Hair_Buns", "Hair_BuzzedFemale"]),
}

ANIMATIONS = [
    "Idle_Loop", "Idle_Talking_Loop", "Walk_Loop", "Walk_Formal_Loop", "Sprint_Loop", "Interact",
    "Sitting_Idle_Loop", "Sitting_Talking_Loop", "Dance_Loop", "Jump_Start", "Jump_Loop", "Jump_Land",
    "Death01", "Hit_Head", "Fixing_Kneeling", "Crouch_Idle_Loop", "PickUp_Table", "Push_Loop",
]

# vêtement -> (os qui le portent, décalage vers l'extérieur en m, lissage)
CLOTHES = {
    "Shirt": ({"spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"},
              0.022, 6),
    "Pants": ({"pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"}, 0.016, 8),
    "Shoes": ({"foot_l", "foot_r", "ball_l", "ball_r", "ball_leaf_l", "ball_leaf_r"}, 0.008, 2),
}
# rangées de faces ajoutées sous le t-shirt pour qu'il recouvre la ceinture
SHIRT_HEM_RINGS = 3
CLOTH_COLORS = {"Shirt": (0.55, 0.55, 0.55), "Pants": (0.12, 0.14, 0.2), "Shoes": (0.05, 0.05, 0.05)}
CLOTH_ROUGHNESS = {"Shirt": 0.85, "Pants": 0.8, "Shoes": 0.45}


# --- Scène -----------------------------------------------------------------------------

def clear_all() -> None:
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for coll in list(bpy.data.collections):
        bpy.data.collections.remove(coll)
    for block in (bpy.data.actions, bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.images):
        for item in list(block):
            block.remove(item)


def import_gltf(path: Path) -> list[bpy.types.Object]:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [o for o in bpy.data.objects if o not in before]


def drop(objects: list[bpy.types.Object]) -> None:
    for obj in objects:
        data = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if data is not None and data.users == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Armature):
                bpy.data.armatures.remove(data)


def base_name(name: str) -> str:
    return name.split(".")[0]


# --- Animations ----------------------------------------------------------------------------

def load_animations() -> dict[str, bpy.types.Action]:
    objects = import_gltf(UAL)
    actions = {}
    for action in bpy.data.actions:
        key = base_name(action.name)
        if key in ANIMATIONS:
            action.use_fake_user = True
            action.name = key
            actions[key] = action
    drop(objects)
    for action in list(bpy.data.actions):
        if action.name not in actions:
            bpy.data.actions.remove(action)
    missing = [a for a in ANIMATIONS if a not in actions]
    if missing:
        raise RuntimeError(f"animations absentes : {missing}")
    return actions


def attach_animations(armature: bpy.types.Object, actions: dict[str, bpy.types.Action]) -> None:
    if armature.animation_data is None:
        armature.animation_data_create()
    data = armature.animation_data
    for track in list(data.nla_tracks):
        data.nla_tracks.remove(track)
    for name in ANIMATIONS:
        action = actions[name]
        track = data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, int(action.frame_range[0]), action)
        if hasattr(strip, "action_slot") and len(action.slots) > 0:
            strip.action_slot = action.slots[0]
        track.mute = True
    data.action = None


# --- Vêtements ------------------------------------------------------------------------------

def dominant_bones(body: bpy.types.Object) -> list[str]:
    names = {g.index: g.name for g in body.vertex_groups}
    result = []
    for vert in body.data.vertices:
        best = max(vert.groups, key=lambda g: g.weight, default=None)
        result.append(names.get(best.group, "") if best is not None else "")
    return result


def zone_faces(body: bpy.types.Object, bones_of_vertex: list[str], bones: set[str]) -> set[int]:
    return {p.index for p in body.data.polygons if all(bones_of_vertex[v] in bones for v in p.vertices)}


def grow(body: bpy.types.Object, faces: set[int], rings: int) -> set[int]:
    mesh = body.data
    result = set(faces)
    for _ in range(rings):
        verts = {v for i in result for v in mesh.polygons[i].vertices}
        result |= {p.index for p in mesh.polygons if verts.intersection(p.vertices)}
    return result


def cloth_material(name: str) -> bpy.types.Material:
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    color = CLOTH_COLORS[name]
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
    bsdf.inputs["Roughness"].default_value = CLOTH_ROUGHNESS[name]
    return material


def make_cloth(body: bpy.types.Object, faces: set[int], name: str, offset: float, smooth: int) -> bpy.types.Object:
    """Copie la zone du corps, la gonfle et la lisse : un vêtement qui suit le squelette."""
    cloth = body.copy()
    cloth.data = body.data.copy()
    cloth.name = name
    cloth.data.name = name
    for coll in body.users_collection:
        coll.objects.link(cloth)
    bm = bmesh.new()
    bm.from_mesh(cloth.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in faces], context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    border = {v for v in bm.verts if v.is_boundary}
    for _ in range(smooth):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if v not in border], factor=0.5,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for vert in bm.verts:
        vert.co += vert.normal * offset
    bm.to_mesh(cloth.data)
    bm.free()
    cloth.data.materials.clear()
    cloth.data.materials.append(cloth_material(name))
    for poly in cloth.data.polygons:
        poly.material_index = 0
        poly.use_smooth = True
    return cloth


def hide_covered_skin(body: bpy.types.Object, covered: set[int]) -> None:
    """Retire la peau sous les vêtements, sauf la première rangée près des bords."""
    mesh = body.data
    outside_verts = {v for p in mesh.polygons if p.index not in covered for v in p.vertices}
    removable = [p.index for p in mesh.polygons if p.index in covered and not outside_verts.intersection(p.vertices)]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in removable], context="FACES")
    bm.to_mesh(mesh)
    bm.free()


# --- Assemblage -------------------------------------------------------------------------

def rename_material(obj: bpy.types.Object, name: str) -> None:
    for material in obj.data.materials:
        if material is not None:
            material.name = name


def shrink_images(max_side: int) -> None:
    for image in bpy.data.images:
        width, height = image.size
        if max(width, height) > max_side:
            factor = max_side / max(width, height)
            image.scale(max(1, int(width * factor)), max(1, int(height * factor)))


def build_body(key: str, actions: dict[str, bpy.types.Action]) -> str:
    file_name, body_name, brows_name, hairs = BODIES[key]
    objects = import_gltf(UBC / "Base Characters" / "Godot - UE" / file_name)
    armature = next(o for o in objects if o.type == "ARMATURE")
    armature.name = "Skeleton"
    body = next(o for o in objects if base_name(o.name) == body_name)
    drop([o for o in objects if o.type == "MESH" and (o.parent is None or base_name(o.name) == "Eyebrows")])
    bones_of_vertex = dominant_bones(body)
    covered: set[int] = set()
    parts = []
    for name, (bones, offset, smooth) in CLOTHES.items():
        faces = zone_faces(body, bones_of_vertex, bones)
        covered |= faces
        if name == "Shirt":
            faces = grow(body, faces, SHIRT_HEM_RINGS)
        parts.append(make_cloth(body, faces, name, offset, smooth))
    hide_covered_skin(body, covered)
    body.name = "Body"
    rename_material(body, "Skin")
    for extra_name in [brows_name] + hairs:
        extra = import_gltf(HAIR_DIR / f"{extra_name}.gltf")
        mesh = next(o for o in extra if o.type == "MESH")
        mesh.parent = armature
        for mod in mesh.modifiers:
            if mod.type == "ARMATURE":
                mod.object = armature
        mesh.name = "Eyebrows" if extra_name == brows_name else extra_name
        rename_material(mesh, "Hair")
        drop([o for o in extra if o is not mesh])
        parts.append(mesh)
    for obj in [o for o in armature.children if o.type == "MESH"]:
        if base_name(obj.name) == "Eyes":
            obj.name = "Eyes"
    attach_animations(armature, actions)
    shrink_images(512)
    return export(armature, key)


def export(armature: bpy.types.Object, key: str) -> str:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{key}.glb"
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    for child in armature.children:
        child.select_set(True)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True,
                              export_yup=True, export_image_format="JPEG", export_jpeg_quality=85,
                              export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_cameras=False, export_lights=False)
    tris = sum(len(c.data.loop_triangles) for c in armature.children if c.type == "MESH" and
               c.data.calc_loop_triangles() is None)
    return f"{path.name} {tris} tris {os.path.getsize(path) // 1024} Ko"


def build_all(only: list[str] | None = None) -> list[str]:
    clear_all()
    actions = load_animations()
    report = []
    for key in BODIES:
        if only is not None and key not in only:
            continue
        for obj in list(bpy.data.objects):
            bpy.data.objects.remove(obj, do_unlink=True)
        for block in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.images):
            for item in list(block):
                if item.users == 0:
                    block.remove(item)
        report.append(build_body(key, actions))
    return report


print("\n".join(build_all(globals().get("ONLY"))))
