"""Récupère un modèle Poly Haven et l'allège pour le jeu (web et téléphone).

Lancé par Blender (workflow assets, blender=true) :
    blender --background --factory-startup --python tools/assets/decimate_polyhaven.py -- \
        <id>:<dest>:<triangles> [...]
Le modèle brut va dans art/_out/raw/, le modèle allégé dans art/_out/models/<dest>.glb
(décimation par fusion d'arêtes, chaque objet au même ratio, textures gardées).
"""

from __future__ import annotations

import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fetch_polyhaven  # noqa: E402

OUT = fetch_polyhaven.OUT


def triangles(objects: list) -> int:
    total = 0
    for obj in objects:
        for poly in obj.data.polygons:
            total += len(poly.vertices) - 2
    return total


def lighten(asset_id: str, destination: str, target: int) -> None:
    fetch_polyhaven.fetch_model(asset_id, "1k", f"../raw/{destination}")
    raw = OUT / "raw" / f"{destination}.glb"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(raw))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    before = triangles(meshes)
    ratio = min(1.0, target / max(1, before))
    for obj in meshes:
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        if ratio < 1.0:
            mod = obj.modifiers.new("Lighten", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = ratio
            mod.use_collapse_triangulate = True
            bpy.ops.object.modifier_apply(modifier=mod.name)
    after = triangles(meshes)
    target_path = OUT / "models" / f"{destination}.glb"
    target_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(target_path), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="EXPORT")
    fetch_polyhaven.note(f"lighten\t{asset_id}\t{destination}\t{before} -> {after} triangles"
                         f"\t{target_path.stat().st_size // 1024} Ko")


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for spec in args:
        asset_id, destination, target = spec.split(":")
        lighten(asset_id, destination, int(target))


main()
