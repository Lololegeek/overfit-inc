"""La main nue : maillage MakeHuman préparé par `hand_source.py`, lissé d'un cran,
et ses UV rangées dans un carré. Partagé par le modèle (`make_hands.py`) et par la
cuisson de la peau (`hand_skin.py`). Main gauche : doigts vers -z, dos vers +y,
pouce vers +x, origine au milieu de la paume, mètres."""

from __future__ import annotations

from pathlib import Path

import bpy
import numpy as np

SOURCES = Path(__file__).parent / "sources"
SHEET = 2048
CORNER, SQUARE = (1164, 20), 402
# Bande de l'avant-bras dans la planche d'origine, ramenée dans un coin libre.
ARM_U, ARM_V = 1490, 1626


def _layout(uvs: np.ndarray) -> np.ndarray:
    """UV de la planche MakeHuman → UV du carré de la main (v vers le haut)."""
    px = uvs * SHEET
    arm = px[..., 1] > 1000
    hand = (px - CORNER) / SQUARE
    strip = np.stack([(px[..., 1] - ARM_V) / SQUARE, 1.0 - (px[..., 0] - ARM_U) / SQUARE], axis=-1)
    return np.where(arm[..., None], strip, hand)


class Hand:
    def __init__(self) -> None:
        data = np.load(SOURCES / "hand.npz")
        self.joints = data["joints"].astype(float)
        mesh = bpy.data.meshes.new("bare")
        mesh.from_pydata(data["verts"].tolist(), [], data["faces"].tolist())
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", _layout(data["uvs"]).reshape(-1).astype(np.float32))
        obj = bpy.data.objects.new("bare", mesh)
        bpy.context.scene.collection.objects.link(obj)
        for joint in range(26):
            group = obj.vertex_groups.new(name="J%02d" % joint)
            for index in np.nonzero(data["weights"][:, joint] > 0.004)[0]:
                group.add([int(index)], float(data["weights"][index, joint]), "REPLACE")
        smooth = obj.modifiers.new("Smooth", "SUBSURF")
        smooth.levels = smooth.render_levels = 1
        smooth.boundary_smooth = "PRESERVE_CORNERS"
        done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        soft = done.to_mesh()
        self.verts = np.array([v.co for v in soft.vertices])
        self.normals = np.array([v.normal for v in soft.vertices])
        self.faces = np.array([list(p.vertices) for p in soft.polygons])
        flat = np.zeros(len(soft.loops) * 2, dtype=np.float32)
        soft.uv_layers[0].data.foreach_get("uv", flat)
        self.uvs = flat.reshape(-1, 4, 2).astype(float)
        self.weights = np.zeros((len(soft.vertices), 26))
        for vert in soft.vertices:
            for part in vert.groups:
                self.weights[vert.index, part.group] = part.weight
        done.to_mesh_clear()
        bpy.data.objects.remove(obj)
