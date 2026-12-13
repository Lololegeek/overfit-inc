"""Boutiques garnies : meubles Poly Haven (CC0) remplis de produits Poly Haven
(paquets de cigarettes, conserves, bouteilles, nettoyants, consoles, livres...),
comptoir, cuisine du kebab et décor mural. Chaque meuble garni est fusionné en
un seul objet léger et exporté dans assets/models/street/shop/.

Télécharger d'abord les modèles (python tools/polyhaven_fetch.py model <id> --res 1k),
puis dans Blender :
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\street_kit.py", encoding="utf-8").read())
    exec(open(r"D:\\Code 2\\JeuIA\\art\\blender\\shop_dressing.py", encoding="utf-8").read())
"""

import random

FOLDER = "shop"

# Produit -> (id Poly Haven, objets gardés ou None, triangles max par objet, échelle)
PRODUCTS = {
    "cigarettes": ("cigarette_pack", ["cigarette_pack_main"], 60, 1.0),
    "pantry": ("long_life_food", None, 160, 1.0),
    "cans": ("russian_food_cans_01", None, 120, 1.0),
    "wine": ("wine_bottles_01", None, 180, 1.0),
    "cleaner": ("multi_cleaner_bottle", None, 140, 1.0),
    "bleach": ("bleach_bottle", None, 140, 1.0),
    "jerrycan": ("multi_cleaner_5_litre", None, 160, 1.0),
    "spray": ("all_purpose_cleaner", None, 140, 1.0),
    "console": ("gaming_console", ["gaming_console"], 300, 1.0),
    "board": ("circuit_board", None, 200, 1.0),
    "tv": ("television_02", None, 400, 1.0),
    "books": ("book_encyclopedia_set_01", None, 50, 1.0),
    "binders": ("binder_notebook", ["binder_notebook_closed"], 120, 1.0),
    "parcel": ("cardboard_box_01", None, 200, 0.75),
    "crate": ("plastic_crate_02", None, 300, 1.0),
}

# Meuble garni -> (id du meuble, objets gardés, échelle, rotation Z, triangles max du meuble,
#                  produits par niveau (du bas vers le haut), écart entre produits)
SHELVES = {
    "shelf_tabac": ("wooden_display_shelves_01", None, 1.0, 90.0, 3000,
                    [[], ["cigarettes"], ["cigarettes"], ["cigarettes"], ["wine"]], 0.01),
    "shelf_grocery": ("steel_frame_shelves_02", None, 1.0, 0.0, 3000,
                      [["jerrycan"], ["pantry", "cans"], ["cans", "pantry"], ["wine"], ["parcel"]], 0.015),
    "shelf_cleaning": ("worn_metal_rack", None, 1.0, 0.0, 3500,
                       [["jerrycan"], ["cleaner", "bleach", "spray"], ["spray", "cleaner"], ["bleach", "cleaner"]], 0.03),
    "shelf_tech": ("steel_frame_shelves_01", None, 0.1, 0.0, 3000,
                   [["parcel"], ["console", "board"], ["tv"], ["board", "console"], ["parcel"]], 0.05),
    "shelf_parcels": ("steel_frame_shelves_03", ["steel_frame_shelves_03"], 1.0, 0.0, 4000,
                      [["parcel"], ["parcel"], ["parcel"], ["parcel"], ["parcel"]], 0.04),
    "bookshelf": ("wooden_bookshelf_worn", None, 1.0, 0.0, 5000,
                  [["books"], ["books", "binders"], ["books"], ["binders", "books"], ["books"]], 0.02),
}

# Meubles et décors simples : id -> (nom exporté, objets gardés, échelle, rotation Z, triangles max)
SINGLES = {
    "vintage_wooden_drawer_01": ("shop_counter", None, 1.0, 0.0, 5000),
    "electric_stove": ("kitchen_stove", None, 1.0, 180.0, 5000),
    "vintage_microwave": ("kitchen_oven", None, 0.55, 0.0, 3000),
    "hanging_picture_frame_03": ("frame_small", ["hanging_picture_frame_03"], 1.0, 0.0, 600),
    "dartboard": ("dartboard", None, 1.0, 0.0, 1500),
    "security_camera_01": ("security_camera", None, 1.0, 0.0, 1500),
    "boombox": ("boombox", None, 1.0, 0.0, 2000),
    "CashRegister_01": ("cash_register_old", None, 0.7, 180.0, 3000),
}

LEVEL_MIN_AREA = 0.18  # part de l'emprise du meuble pour compter comme une étagère
LEVEL_MIN_GAP = 0.12   # hauteur libre minimale au-dessus d'une étagère
TOP_CLEARANCE = 0.04


def _keep(asset_id: str, keep: list[str] | None) -> list:
    coll = bpy.data.collections[asset_id]
    objects = [o for o in coll.objects if o.type == "MESH"]
    if keep is not None:
        for obj in list(objects):
            if obj.name.split(".")[0] not in keep:
                bpy.data.objects.remove(obj)
        objects = [o for o in coll.objects if o.type == "MESH"]
    return objects


def _normalize(objects: list, scale: float, rot_z: float) -> None:
    """Applique les transformations, met à l'échelle, tourne et pose au sol centré."""
    worlds = {obj.name: obj.matrix_world.copy() for obj in objects}
    for obj in objects:
        # Les tiroirs sont enfants du meuble : on fige d'abord leur place.
        obj.parent = None
        obj.matrix_world = worlds[obj.name]
    for obj in objects:
        obj.data = obj.data.copy()
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix.Identity(4)
    lo, hi = bounds(objects)
    center = Vector(((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, lo.z))
    transform = Matrix.Rotation(math.radians(rot_z), 4, "Z") @ Matrix.Scale(scale, 4) @ Matrix.Translation(-center)
    for obj in objects:
        obj.data.transform(transform)
        obj.data.update()


def load(asset_id: str, keep: list[str] | None, scale: float, rot_z: float, max_tris: int,
         per_object: bool = False) -> list:
    existing = bpy.data.collections.get(asset_id)
    if existing is not None and not any(o.type == "MESH" for o in existing.objects):
        bpy.data.collections.remove(existing)
    if asset_id not in bpy.data.collections:
        import_polyhaven(asset_id, asset_id)
    objects = _keep(asset_id, keep)
    shrink_images(objects, 512)
    _normalize(objects, scale, rot_z)
    if per_object:
        for obj in objects:
            decimate([obj], max_tris)
    else:
        decimate(objects, max_tris)
    for obj in objects:
        for mod in list(obj.modifiers):
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier=mod.name)
    return objects


_PRODUCT_CACHE: dict[str, list] = {}


def product(key: str) -> list:
    """Variantes d'un produit, préparées une seule fois par exécution."""
    if key not in _PRODUCT_CACHE:
        asset_id, keep, max_tris, scale = PRODUCTS[key]
        objects = load(asset_id, keep, scale, 0.0, max_tris, per_object=True)
        # Un pack de plusieurs produits devient plusieurs variantes.
        _PRODUCT_CACHE[key] = [[o] for o in objects]
    return _PRODUCT_CACHE[key]


def shelf_levels(objects: list) -> list[tuple[float, float, float, float, float]]:
    """Plateaux du meuble : (hauteur, x min, x max, y min, y max), du bas vers le haut."""
    lo, hi = bounds(objects)
    footprint = (hi.x - lo.x) * (hi.y - lo.y)
    found: dict[int, list] = {}
    for obj in objects:
        mesh = obj.data
        for poly in mesh.polygons:
            if poly.normal.z < 0.95:
                continue
            key = round(poly.center.z * 50)
            entry = found.setdefault(key, [0.0, [], []])
            entry[0] += poly.area
            for index in poly.vertices:
                co = mesh.vertices[index].co
                entry[1].append(co.x)
                entry[2].append(co.y)
    levels = []
    for key in sorted(found):
        area, xs, ys = found[key]
        if area < footprint * LEVEL_MIN_AREA:
            continue
        z = key / 50.0
        if levels and z - levels[-1][0] < LEVEL_MIN_GAP:
            continue
        levels.append((z, min(xs), max(xs), min(ys), max(ys)))
    if levels and hi.z - levels[-1][0] < 0.05:
        # Le dessus du meuble est gardé : on peut y poser des cartons.
        pass
    return levels


def _place_copy(source: list, at: Vector, yaw: float, coll) -> list:
    copies = []
    for obj in source:
        copy = obj.copy()
        copy.data = obj.data
        coll.objects.link(copy)
        copy.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z")
        copies.append(copy)
    return copies


def fill(name: str) -> str:
    asset_id, keep, scale, rot_z, max_tris, plan, gap = SHELVES[name]
    furniture = load(asset_id, keep, scale, rot_z, max_tris)
    levels = shelf_levels(furniture)
    rng = random.Random(name)
    coll = collection(f"{FOLDER}/{name}")
    pieces = list(furniture)
    for obj in furniture:
        link(obj, coll)
    variants = {key: product(key) for row in plan for key in row}
    lo, hi = bounds(furniture)
    for index, row in enumerate(plan):
        if index >= len(levels) or not row:
            continue
        z, x0, x1, y0, y1 = levels[index]
        ceiling = levels[index + 1][0] if index + 1 < len(levels) else hi.z + 0.6
        x = x0 + 0.03
        turn = 0
        while True:
            options = variants[row[turn % len(row)]]
            source = options[rng.randrange(len(options))]
            plo, phi = bounds(source)
            width = phi.x - plo.x
            depth = phi.y - plo.y
            height = phi.z - plo.z
            if x + width > x1 - 0.03:
                break
            if z + height > ceiling - TOP_CLEARANCE:
                turn += 1
                if turn > len(row) * 3:
                    break
                continue
            # Une ou deux rangées selon la profondeur, en avant du plateau (vers -y).
            rows = max(1, min(2, int((y1 - y0 - 0.04) / max(depth, 0.01))))
            for depth_index in range(rows):
                y = y0 + 0.02 + depth * 0.5 + depth_index * depth - (plo.y + phi.y) * 0.5
                at = Vector((x - plo.x, y, z - plo.z + 0.002))
                pieces += _place_copy(source, at, math.radians(rng.uniform(-6, 6)), coll)
            x += width + gap
            turn += 1
    merged = join(pieces, name)
    return export([merged], f"{FOLDER}/{name}")


def single(asset_id: str) -> str:
    name, keep, scale, rot_z, max_tris = SINGLES[asset_id]
    objects = load(asset_id, keep, scale, rot_z, max_tris)
    coll = collection(f"{FOLDER}/{name}")
    for obj in objects:
        link(obj, coll)
    return export(objects, f"{FOLDER}/{name}")


def dress_all(only: list[str] | None = None) -> list[str]:
    _PRODUCT_CACHE.clear()
    assets = [entry[0] for entry in PRODUCTS.values()] + [entry[0] for entry in SHELVES.values()] + list(SINGLES)
    for asset_id in assets:
        # Repart des fichiers téléchargés : pas de double mise à l'échelle.
        stale = bpy.data.collections.get(asset_id)
        if stale is not None:
            for obj in list(stale.objects):
                bpy.data.objects.remove(obj)
            bpy.data.collections.remove(stale)
    report = []
    for name in SHELVES:
        if only is None or name in only:
            report.append(fill(name))
            bpy.data.collections[f"{FOLDER}/{name}"].hide_viewport = True
    for asset_id, entry in SINGLES.items():
        if only is None or entry[0] in only:
            report.append(single(asset_id))
            bpy.data.collections[f"{FOLDER}/{entry[0]}"].hide_viewport = True
    return report


print("\n".join(dress_all(globals().get("ONLY"))))
