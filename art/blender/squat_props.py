"""Mobilier du squat (immeuble abandonné de la rue) : modèles Poly Haven (CC0)
allégés, posés au sol et exportés dans assets/models/street/squat/.

Télécharger d'abord les modèles (python tools/polyhaven_fetch.py model <id> --res 1k),
puis dans Blender :
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\street_kit.py", encoding="utf-8").read())
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\squat_props.py", encoding="utf-8").read())
"""

FOLDER = "squat"

# id Poly Haven -> (nom exporté, objets gardés ou None, échelle, rotation Z, triangles max)
PROPS = {
    "sofa_03": ("squat_sofa", None, 0.85, 0.0, 3000),
    "old_bed_frame": ("squat_bed", None, 1.0, 90.0, 3000),
    "trashbag": ("trash_bag", None, 1.0, 0.0, 800),
    "old_tyre": ("old_tyre", None, 1.0, 0.0, 1000),
    "barrel_stove": ("barrel_stove", None, 1.0, 0.0, 1800),
    "plastic_monobloc_chair_01": ("monobloc_chair", None, 1.0, 0.0, 1200),
    "spray_paint_bottles": ("spray_cans", ["spray_paint_bottles_dirty"], 1.0, 0.0, 800),
    "cement_bag": ("cement_bag", None, 1.0, 0.0, 600),
    "portable_generator": ("generator", None, 1.0, 0.0, 2500),
    "pull_chain_light_socket": ("bare_bulb", ["pull_chain_light_socket"], 1.0, 0.0, 300),
    "compost_bag_02": ("rubble_bag", None, 1.0, 0.0, 900),
    "wooden_crate_02": ("wooden_crate", ["wooden_crate_02_crate"], 1.0, 0.0, 1000),
    "plastic_bottle_gallon": ("water_jug", None, 1.0, 0.0, 500),
    "can_rusted": ("rusty_can", None, 1.0, 0.0, 300),
}


def build_squat_props(only: list[str] | None = None) -> list[str]:
    report = []
    for asset_id, (name, keep, scale, rot_z, max_tris) in PROPS.items():
        if only is not None and name not in only:
            continue
        stale = bpy.data.collections.get(asset_id) or bpy.data.collections.get(f"{FOLDER}/{name}")
        if stale is not None:
            for obj in list(stale.objects):
                bpy.data.objects.remove(obj)
            bpy.data.collections.remove(stale)
        objects = import_polyhaven(asset_id, asset_id)
        shrink_images(objects, 512)
        report.append(prepare(asset_id, keep, f"{FOLDER}/{name}", scale, rot_z, max_tris))
        bpy.data.collections[f"{FOLDER}/{name}"].hide_viewport = True
    return report


print("\n".join(build_squat_props(globals().get("ONLY"))))
