"""Les mains du joueur : un gant d'assembleur, tricot gris dessus, enduction sombre
côté paume et bout des doigts. Une seule peau, tirée d'un champ de distances, et un
os par articulation du suivi des mains (noms « J00 » à « J25 », ordre d'OpenXR) :
`VrHandSkin` pose ces os sur la vraie main ou sur le volant.

Repère au repos : doigts vers -z, paume vers -y, origine au milieu de la paume."""

from __future__ import annotations

import math
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

from kit import TO_BLENDER, _material, rgb
from registry import model

WRIST = 1
# Départ de chaque doigt (vers les doigts, vers le pouce), phalanges, éventail au repos.
FINGERS = [((0.038, 0.027), (0.043, 0.026, 0.022), 7.0), ((0.042, 0.005), (0.048, 0.030, 0.024), 1.5),
           ((0.037, -0.017), (0.044, 0.028, 0.023), -5.0), ((0.028, -0.037), (0.034, 0.020, 0.020), -13.0)]
RADII = [(0.0122, 0.0101, 0.0090, 0.0079), (0.0124, 0.0103, 0.0092, 0.0081), (0.0118, 0.0098, 0.0087, 0.0077), (0.0106, 0.0087, 0.0077, 0.0069)]
THUMB_RADII = (0.0165, 0.0128, 0.0112, 0.0092)
KNIT = "#a0a4b0"
DIP = "#3a3d46"
CUFF = "#4a3d8a"
STEP = 0.0019


def _joints(side: int) -> np.ndarray:
    """Les 26 articulations au repos. `side` : 0 main gauche, 1 main droite."""
    up = np.array((1.0, 0, 0)) if side == 0 else np.array((-1.0, 0, 0))
    ahead = np.array((0, 0, -1.0))
    facing = np.array((0, -1.0, 0))
    at = np.zeros((26, 3))
    at[WRIST] = -ahead * 0.075
    for i, (spread, bones, fan) in enumerate(FINGERS):
        base = 6 + i * 5
        at[base] = -ahead * 0.045 + up * spread[1] * 0.6
        at[base + 1] = ahead * spread[0] + up * spread[1] - facing * 0.004
        turn = math.radians(fan)
        way = ahead * math.cos(turn) + up * math.sin(turn)
        bend = 0.0
        for k, length in enumerate(bones):
            bend += (0.14, 0.2, 0.14)[k]
            at[base + 2 + k] = at[base + 1 + k] + (way * math.cos(bend) + facing * math.sin(bend)) * length
    root = -ahead * 0.038 + up * 0.022 + facing * 0.010
    tip = root + ahead * 0.066 + up * 0.056 + facing * 0.02
    bulge = up * 0.011
    at[2], at[3], at[4], at[5] = root, root + (tip - root) * 0.42 + bulge, root + (tip - root) * 0.74 + bulge * 0.8, tip
    return at


def _cone(p: np.ndarray, a, b, ra: float, rb: float) -> np.ndarray:
    """Distance à un tronc de cône arrondi (approchée, suffisante ici)."""
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(1e-9, ab @ ab), 0.0, 1.0)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1) - (ra + (rb - ra) * t)


def _blend(a: np.ndarray, b: np.ndarray, k: float) -> np.ndarray:
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def _field(p: np.ndarray, at: np.ndarray) -> np.ndarray:
    """Champ de distances de la main entière."""
    side = np.sign(at[7][0])
    across = np.array((side, 0.0, 0.0))
    palm = None
    for i in range(4):
        base = 6 + i * 5
        start = at[WRIST] + across * (0.012 - i * 0.008) + np.array((0, 0.0, -0.006))
        bone = _blend(_cone(p, start, at[base + 1] + np.array((0, -0.003, 0.004)), 0.0185, RADII[i][0] * 1.02),
                      _cone(p, start + np.array((0, -0.004, 0)), at[base + 1] + np.array((0, -0.008, 0.02)), 0.0165, 0.0098), 0.006)
        palm = bone if palm is None else _blend(palm, bone, 0.011)
    # Base du pouce et bord de la paume : deux muscles sous la peau.
    palm = _blend(palm, _cone(p, at[2] + np.array((0, -0.002, 0.006)), at[3], 0.0185, THUMB_RADII[1] * 1.02), 0.014)
    palm = _blend(palm, _cone(p, at[WRIST] + across * -0.022 + np.array((0, -0.006, -0.02)), at[22] + np.array((0, -0.006, 0.022)), 0.0125, 0.0105), 0.012)
    palm = _blend(palm, _cone(p, at[2], at[7] + np.array((0, -0.004, 0.02)), 0.012, 0.0085), 0.014)
    chains = [([at[7 + i * 5 + k] for k in range(4)], RADII[i]) for i in range(4)] + [([at[2 + k] for k in range(4)], THUMB_RADII)]
    result = palm
    for points, radii in chains:
        finger = None
        for k in range(3):
            bone = _cone(p, points[k], points[k + 1], radii[k], radii[k + 1])
            finger = bone if finger is None else _blend(finger, bone, 0.0025)
        # Pulpe du dernier doigt, un peu plus pleine côté paume.
        middle = points[2] * 0.35 + points[3] * 0.65 + np.array((0, -0.0012, 0))
        finger = _blend(finger, np.linalg.norm(p - middle, axis=1) - radii[3] * 1.04, 0.003)
        result = np.minimum(result, _blend(palm, finger, 0.0075))
    return result


def _surface(at: np.ndarray) -> tuple:
    """Maille le champ (surface nets) puis recolle les sommets dessus."""
    low = at.min(axis=0) - 0.03
    high = at.max(axis=0) + 0.03
    size = np.ceil((high - low) / STEP).astype(int) + 1
    axes = [low[k] + STEP * np.arange(size[k]) for k in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1).reshape(-1, 3)
    values = _field(grid, at).reshape(size)
    inside = values < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cells = tuple(s - 1 for s in size)
    count = sum(inside[i:i + cells[0], j:j + cells[1], k:k + cells[2]].astype(int) for i, j, k in corners)
    active = np.argwhere((count > 0) & (count < 8))
    index = -np.ones(cells, dtype=int)
    index[tuple(active.T)] = np.arange(len(active))
    verts = low + (active + 0.5) * STEP
    for _ in range(4):
        d = _field(verts, at)
        slope = np.stack([(_field(verts + np.eye(3)[k] * 4e-4, at) - d) / 4e-4 for k in range(3)], axis=1)
        slope /= np.maximum(1e-6, np.linalg.norm(slope, axis=1))[:, None]
        verts = verts - slope * np.clip(d, -STEP, STEP)[:, None]
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        shift = np.zeros(3, dtype=int)
        shift[axis] = 1
        a = inside[tuple(slice(0, s - shift[k]) for k, s in enumerate(size))]
        b = inside[tuple(slice(shift[k], None) for k in range(3))]
        for sign, edges in ((1, np.argwhere(a & ~b)), (-1, np.argwhere(~a & b))):
            for e in edges:
                if e[u] < 1 or e[v] < 1:
                    continue
                ring = []
                for du, dv in ((1, 1), (0, 1), (0, 0), (1, 0)):
                    c = e.copy()
                    c[u] -= du
                    c[v] -= dv
                    ring.append(index[tuple(c)])
                faces.append(ring if sign > 0 else ring[::-1])
    return verts, faces


def _weights(p: np.ndarray, at: np.ndarray) -> list:
    """Pour chaque point, ses quatre os les plus proches et leur part."""
    segments = [(WRIST, at[WRIST] + np.array((0, 0, 0.08)), at[WRIST] * 0.45, 0.02)]
    for first, last in ((2, 5), (6, 10), (11, 15), (16, 20), (21, 25)):
        for k in range(first, last):
            segments.append((k, at[k], at[k + 1], 0.012))
    distance = np.stack([_cone(p, a, b, r, r) for _bone, a, b, r in segments], axis=1)
    near = distance.min(axis=1, keepdims=True)
    share = np.exp(-(distance - near) / 0.0042)
    result = []
    for row in share:
        best = np.argsort(-row)[:4]
        total = row[best].sum()
        result.append([(segments[i][0], float(row[i] / total)) for i in best if row[i] / total > 0.01])
    return result


def _hand(m, side: int) -> None:
    m.grounded = False
    m.shade_reach, m.shade_force, m.shade_rays = 0.03, 0.5, 32
    at = _joints(side)
    verts, faces = _surface(at)
    bm = bmesh.new()
    made = [bm.verts.new(v) for v in verts]
    for face in faces:
        if len(set(face)) == 4:
            bm.faces.new([made[i] for i in face])
    mesh = bpy.data.meshes.new("hand")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("hand", mesh)
    bpy.context.scene.collection.objects.link(obj)
    lighter = obj.modifiers.new("Lighter", "DECIMATE")
    lighter.ratio = 0.2
    done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    bm = bmesh.new()
    bm.from_mesh(done)
    bpy.data.objects.remove(obj)
    m.add(bm, "OF_cloth", KNIT, sharp=180.0)
    _dip(m, at)
    # Bord-côte : des côtes tricotées et un ourlet violet, au départ de la manche.
    with m.push(at=tuple(at[WRIST]), rot=(90, 0, 0)):
        m.lathe([(0.0236, -0.012), (0.0262, 0.0), (0.027, 0.012), (0.0264, 0.025), (0.0266, 0.036), (0.0274, 0.046)], mat="OF_cloth", color=KNIT, seg=54,
                wave=lambda a, y: (1.0 + 0.16 * abs(math.cos(a))) * (1.0 + 0.011 * math.cos(a * 27)))
        m.lathe([(0.0276, 0.0455), (0.0286, 0.047), (0.0288, 0.051), (0.028, 0.0545), (0.026, 0.0555), (0.0, 0.054)], mat="OF_cloth", color=CUFF, seg=48,
                wave=lambda a, y: 1.0 + 0.16 * abs(math.cos(a)))
    m.export = lambda folder: _export(m, folder, at)


def _dip(m, at: np.ndarray) -> None:
    """Enduction : la paume et le bout des doigts trempés dans le latex sombre."""
    bm = m.meshes["OF_cloth"]
    layer = bm.loops.layers.float_color["Col"]
    knit, dip = np.array(rgb(KNIT)[:3]), np.array(rgb(DIP)[:3])
    tips = [(at[k], at[k - 1]) for k in (5, 10, 15, 20, 25)]
    back = TO_BLENDER.inverted()
    for vert in bm.verts:
        p = back @ vert.co
        normal = back.to_3x3() @ vert.normal
        amount = min(1.0, max(0.0, (-normal.y - 0.02) / 0.16))
        # La vague de l'enduction remonte un peu entre les doigts.
        amount *= min(1.0, max(0.0, (0.052 - p.z + 0.004 * math.sin(p.x * 210)) / 0.004))
        for tip, before in tips:
            along = Vector(tip - before).normalized()
            reach = (p - Vector(before)).dot(along) / np.linalg.norm(tip - before)
            if (p - Vector(tip)).length < 0.024:
                amount = max(amount, min(1.0, max(0.0, (reach - 0.42) / 0.12)))
        color = knit + (dip - knit) * amount
        for loop in vert.link_loops:
            loop[layer] = (*color, 1.0)


def _export(m, folder: Path, at: np.ndarray) -> str:
    """Comme `Model.export`, avec un squelette : un os par articulation."""
    total = m.triangles()
    m._shade_contacts()
    merged = bmesh.new()
    mesh = bpy.data.meshes.new("Glove")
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
    obj = bpy.data.objects.new("Glove", mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.color_attributes.active_color = mesh.color_attributes["Col"]
    mesh.color_attributes.render_color_index = 0
    armature = bpy.data.armatures.new("Bones")
    rig = bpy.data.objects.new("Bones", armature)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for index, spot in enumerate(at):
        bone = armature.edit_bones.new("J%02d" % index)
        bone.head = TO_BLENDER @ Vector(spot)
        bone.tail = bone.head + Vector((0, 0.01, 0))
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {index: obj.vertex_groups.new(name="J%02d" % index) for index in range(26)}
    back = TO_BLENDER.inverted()
    points = np.array([back @ v.co for v in mesh.vertices])
    for index, parts in enumerate(_weights(points, at)):
        for bone, share in parts:
            groups[bone].add([index], share, "REPLACE")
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
