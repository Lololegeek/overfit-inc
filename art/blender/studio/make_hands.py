"""Les mains du joueur : deux mains nues anatomiques (MakeHuman, `hand_mesh.py`)
sorties d'une manche de sweat, avec un os par articulation du suivi des mains (noms
« J00 » à « J25 », ordre d'OpenXR). `VrHandSkin` pose ces os sur la vraie main ou sur
le volant. La peau est cuite par `hand_skin.py`.

Repère au repos : doigts vers -z, paume vers -y, origine au milieu de la paume."""

from __future__ import annotations

import math
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

from hand_mesh import Hand
from kit import TO_BLENDER, _material, shade
from registry import model

WRIST = 1
HOODIE = "#5a4c94"
# Demi-largeurs du poignet sous la manche ; la montre se porte juste avant.
WIDE, TALL = 0.0295, 0.0262
CUFF_AT = 0.043


def _bare(m, hand: Hand, side: int) -> None:
    """La peau, avec ses propres UV."""
    bm = m.meshes.setdefault("OF_skin", bmesh.new())
    uv = bm.loops.layers.uv.verify()
    col = bm.loops.layers.float_color.new("Col")
    made = [bm.verts.new(TO_BLENDER @ Vector(v)) for v in hand.verts]
    for face, corners in zip(hand.faces, hand.uvs):
        order = range(4) if side == 0 else (3, 2, 1, 0)
        polygon = bm.faces.new([made[face[k]] for k in order])
        polygon.smooth = True
        for loop, k in zip(polygon.loops, order):
            loop[uv].uv = corners[k]
            loop[col] = (1.0, 1.0, 1.0, 1.0)
    bm.normal_update()


def _oval(a: float) -> float:
    return 1.0 / math.hypot(math.cos(a) / WIDE, math.sin(a) / TALL)


def _sleeve(m) -> None:
    """Bord-côte serré, puis le molleton qui fait un bourrelet."""
    dark = shade(HOODIE, 0.78)
    with m.push(at=(0, 0, 0), rot=(90, 0, 0)):
        m.lathe([(0.99, 0.006), (1.0, 0.001), (1.05, 0.0), (1.09, 0.0025), (1.10, 0.012), (1.10, 0.022), (1.12, 0.030), (1.10, 0.034)],
                mat="OF_fabric", color=dark, seg=132, sharp=70, wave=lambda a, _y: _oval(a) * (1.0 + 0.016 * math.cos(a * 33)))
        puffs = [(1.08, 0.030), (1.20, 0.0335), (1.31, 0.040), (1.36, 0.050), (1.33, 0.062), (1.36, 0.074), (1.42, 0.088), (1.40, 0.100), (1.30, 0.108),
                 (0.9, 0.112), (0.0, 0.112)]
        m.lathe(puffs, mat="OF_fabric", color=HOODIE, seg=44, sharp=80,
                wave=lambda a, y: _oval(a) * (1.0 + 0.022 * math.sin(3 * a + y * 90) + 0.016 * math.sin(5 * a - y * 140)))


def _hand(m, side: int) -> None:
    m.grounded = False
    m.shade_reach, m.shade_force, m.shade_rays = 0.022, 0.42, 32
    hand = Hand()
    if side == 1:
        hand.verts = hand.verts * (-1.0, 1.0, 1.0)
        hand.joints = hand.joints * (-1.0, 1.0, 1.0)
    _bare(m, hand, side)
    with m.push(at=tuple(hand.joints[WRIST] + (0, 0, CUFF_AT))):
        _sleeve(m)
    m.export = lambda folder: _export(m, folder, hand)


def _export(m, folder: Path, hand: Hand) -> str:
    """Comme `Model.export`, avec un squelette : un os par articulation."""
    total = m.triangles()
    m._shade_contacts()
    merged = bmesh.new()
    mesh = bpy.data.meshes.new("Hand")
    for index, (mat, bm) in enumerate(m.meshes.items()):
        for face in bm.faces:
            face.material_index = index
        temp = bpy.data.meshes.new("temp")
        bm.to_mesh(temp)
        merged.from_mesh(temp)
        bpy.data.meshes.remove(temp)
        mesh.materials.append(_material(mat))
    merged.to_mesh(mesh)
    merged.free()
    obj = bpy.data.objects.new("Hand", mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.color_attributes.active_color = mesh.color_attributes["Col"]
    mesh.color_attributes.render_color_index = 0
    armature = bpy.data.armatures.new("Bones")
    rig = bpy.data.objects.new("Bones", armature)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for index, spot in enumerate(hand.joints):
        bone = armature.edit_bones.new("J%02d" % index)
        bone.head = TO_BLENDER @ Vector(spot)
        bone.tail = bone.head + Vector((0, 0.01, 0))
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = [obj.vertex_groups.new(name="J%02d" % index) for index in range(26)]
    # La peau est versée la première : ses sommets gardent leur rang.
    count = len(hand.verts)
    for index, row in enumerate(hand.weights):
        best = np.argsort(-row)[:4]
        for bone in best[row[best] > 0.004]:
            groups[bone].add([index], float(row[bone] / row[best].sum()), "REPLACE")
    groups[WRIST].add(list(range(count, len(mesh.vertices))), 1.0, "REPLACE")
    obj.modifiers.new("Skin", "ARMATURE").object = rig
    obj.parent = rig
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    rig.select_set(True)
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / (m.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_apply=False, export_yup=True,
                              export_animations=False, export_skins=True, export_def_bones=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_active_vertex_color_when_no_material=False)
    bpy.data.objects.remove(obj)
    bpy.data.objects.remove(rig)
    for bm in m.meshes.values():
        bm.free()
    m.meshes = {}
    return "%-20s %6d triangles, 26 os, %d Ko" % (m.name, total, path.stat().st_size // 1024)


@model("vr")
def hand_left(m) -> None:
    _hand(m, 0)


@model("vr")
def hand_right(m) -> None:
    _hand(m, 1)
