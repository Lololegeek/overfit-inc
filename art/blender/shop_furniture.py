"""Mobilier scanné des boutiques de la rue (Poly Haven, CC0), allégé et exporté
dans assets/models/street/shop/.

Télécharger d'abord les modèles :
    python tools/polyhaven_fetch.py model <id> --res 1k
puis dans Blender :
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\street_kit.py").read())
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\shop_furniture.py").read())
"""

# id Poly Haven -> (nom exporté, échelle, rotation Z en degrés, triangles max)
FURNITURE = {
    "wooden_display_shelves_01": ("display_shelves", 1.0, 90.0, 6000),  # livré de profil
    "steel_frame_shelves_01": ("steel_shelves", 0.1, 0.0, 6000),  # livré en décimètres
    "bar_chair_round_01": ("bar_stool", 1.0, 0.0, 3000),
    "metal_stool_01": ("metal_stool", 1.0, 0.0, 3000),
    "CoffeeCart_01": ("coffee_cart", 1.0, 0.0, 9000),
    "modern_arm_chair_01": ("armchair", 1.0, 0.0, 5000),
    "Television_01": ("crt_tv", 1.0, 0.0, 4000),
    "classic_laptop": ("laptop", 1.0, 0.0, 4000),
    "standing_chalkboard_01": ("chalkboard", 1.0, 0.0, 3000),
    "coffee_table_round_01": ("round_table", 1.0, 0.0, 4000),
    "metal_office_desk": ("office_desk", 1.0, 0.0, 6000),
    "tool_cart": ("tool_cart", 1.0, 0.0, 6000),
    "potted_plant_04": ("potted_plant", 3.2, 0.0, 6000),  # plante de comptoir agrandie en plante d'intérieur
    "WetFloorSign_01": ("wet_floor_sign", 1.0, 0.0, 1500),
}
FOLDER = "shop"


def export_furniture(only: list[str] | None = None) -> list[str]:
    report = []
    for asset_id, (name, scale, rot_z, max_tris) in FURNITURE.items():
        if only is not None and asset_id not in only:
            continue
        objects = import_polyhaven(asset_id, asset_id)
        shrink_images(objects, 512)
        (OUT / FOLDER).mkdir(parents=True, exist_ok=True)
        report.append(prepare(asset_id, None, f"{FOLDER}/{name}", scale, rot_z, max_tris))
        coll = bpy.data.collections.get(f"{FOLDER}/{name}")
        if coll is not None:
            coll.hide_viewport = True
    return report


print("\n".join(export_furniture(globals().get("ONLY"))))
