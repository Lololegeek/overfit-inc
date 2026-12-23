"""Camionnette du kebab, version 2 : formes arrondies, sans Blender.

Chaque volume est l'enveloppe convexe de petites sphères posées aux coins,
ce qui donne des arêtes arrondies. Les noms des matières sont ceux du kit de
rue (« Paint » est repeinte par le jeu). Repère glTF : Y en haut, cabine
vers +Z, comptoir côté +X.

Usage : python tools/assets/food_truck_v2.py assets/models/street/food_truck.glb
"""
import sys

import numpy as np
import trimesh
from scipy.spatial import cKDTree
from trimesh.visual.material import PBRMaterial


def material(name, rgb, rough, metal=0.0, emit=0.0):
    color = [rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0]
    return PBRMaterial(name=name, baseColorFactor=color, roughnessFactor=rough, metallicFactor=metal,
                       emissiveFactor=[c * emit for c in color[:3]] if emit > 0 else None)


def hexc(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


MATS = {
    "body": material("StreetWhitePaint", hexc("eeeeea"), 0.45),
    "paint": material("Paint", hexc("6d28d9"), 0.25, 0.2),
    "glass": material("StreetDarkGlass", hexc("1d2630"), 0.08, 0.3),
    "chrome": material("StreetChrome", hexc("d8dde3"), 0.12, 1.0),
    "rubber": material("StreetRubber", hexc("1b1b1d"), 0.85),
    "steel": material("StreetSteel", hexc("9aa0a8"), 0.35, 0.9),
    "dark": material("StreetDarkMetal", hexc("2b2d33"), 0.45, 0.8),
    "head": material("StreetHeadlight", hexc("fff6d8"), 0.1, 0.0, 1.5),
    "tail": material("StreetTaillight", hexc("c3101a"), 0.2, 0.0, 1.2),
}

parts = []


def add(name, mesh, mat):
    mesh.visual = trimesh.visual.TextureVisuals(material=MATS[mat])
    parts.append((name, mesh))


def rounded_hull(points, radius, subdiv=2):
    """Enveloppe de sphères ; chaque sommet garde la normale de sa sphère, ce
    qui donne des faces planes nettes et des arrondis lisses."""
    ball = trimesh.creation.icosphere(subdivisions=subdiv, radius=radius)
    centers = np.vstack([np.repeat(np.array([p], dtype=float), len(ball.vertices), axis=0) for p in points])
    cloud = np.vstack([ball.vertices + np.array(p) for p in points])
    hull = trimesh.convex.convex_hull(cloud)
    _, index = cKDTree(cloud).query(hull.vertices)
    normals = hull.vertices - centers[index]
    normals /= np.linalg.norm(normals, axis=1, keepdims=True)
    return trimesh.Trimesh(vertices=hull.vertices, faces=hull.faces, vertex_normals=normals, process=False)


def prism(profile_zy, half_width, radius):
    """Profil (z, y) extrudé sur ±half_width en X, arêtes arrondies."""
    pts = []
    for z, y in profile_zy:
        for x in (-half_width + radius, half_width - radius):
            pts.append((x, y, z))
    return rounded_hull(pts, radius)


def rbox(center, size, radius):
    cx, cy, cz = center
    hx, hy, hz = (s * 0.5 - radius for s in size)
    pts = [(cx + sx * hx, cy + sy * hy, cz + sz * hz) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    return rounded_hull(pts, radius)


def disc(center, radius, depth, axis, sections=32):
    mesh = trimesh.creation.cylinder(radius=radius, height=depth, sections=sections)
    if axis == "x":
        mesh.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, [0, 1, 0]))
    elif axis == "z":
        pass
    elif axis == "y":
        mesh.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, [1, 0, 0]))
    mesh.apply_translation(center)
    return mesh


HALF = 1.1
R = 0.14
# Profil de la caisse (z, y), cabine en +Z.
BODY = [(-2.6, 0.45), (2.6, 0.45), (2.6, 1.3), (2.38, 1.55), (1.6, 2.75), (-2.6, 2.75)]
add("FtBody", prism([(z - np.sign(z) * R * 0.2, y) for z, y in BODY], HALF, R), "body")
# Bande de couleur et jupe basse.
add("FtStripe", prism([(-2.62, 0.95), (2.62, 0.95), (2.62, 1.22), (-2.62, 1.22)], HALF + 0.015, 0.06), "paint")
add("FtSkirt", prism([(-2.5, 0.42), (2.5, 0.42), (2.5, 0.56), (-2.5, 0.56)], HALF + 0.01, 0.05), "dark")
# Pare-brise incliné et vitres de la cabine.
slope = np.array([2.38 - 1.6, 1.55 - 2.75])
normal = np.array([-slope[1], slope[0]]) / np.linalg.norm(slope)
a = np.array([1.68, 2.62]) + normal * (R + 0.01)
b = np.array([2.28, 1.7]) + normal * (R + 0.01)
add("FtWindshield", rounded_hull([(x, a[1], a[0]) for x in (-0.92, 0.92)] + [(x, b[1], b[0]) for x in (-0.92, 0.92)], 0.03), "glass")
for side in (-1, 1):
    add("FtCabWindow", rbox((side * (HALF + 0.004), 2.1, 1.35), (0.03, 0.5, 0.55), 0.04), "glass")
    add("FtMirror", rbox((side * (HALF + 0.12), 1.8, 1.95), (0.06, 0.18, 0.12), 0.025), "dark")
# Comptoir côté +X : passe-plat, tablette, auvent rayé.
add("FtHatch", rbox((HALF + 0.004, 1.85, -0.45), (0.03, 0.95, 2.3), 0.05), "glass")
add("FtHatchFrame", rbox((HALF + 0.01, 1.35, -0.45), (0.04, 0.05, 2.45), 0.02), "steel")
add("FtCounter", rbox((HALF + 0.17, 1.3, -0.45), (0.36, 0.05, 2.4), 0.02), "steel")
for i in range(6):
    z0 = -1.7 + i * 2.5 / 6
    mesh = rbox((0, 0, 0), (0.85, 0.04, 2.5 / 6 - 0.005), 0.015)
    mesh.apply_transform(trimesh.transformations.rotation_matrix(np.radians(-18), [0, 0, 1]))
    mesh.apply_translation((HALF + 0.42, 2.5, z0 + 2.5 / 12))
    add("FtAwning", mesh, "paint" if i % 2 == 0 else "body")
# Enseigne de toit.
add("FtSign", rbox((0, 3.05, -0.6), (0.1, 0.55, 2.1), 0.05), "paint")
for z in (-1.4, 0.2):
    add("FtSignPost", rbox((0, 2.82, z), (0.06, 0.16, 0.06), 0.02), "dark")
# Pare-chocs, calandre, phares, feux.
add("FtBumper", rbox((0, 0.55, 2.74), (2.2, 0.24, 0.2), 0.08), "dark")
add("FtBumperRear", rbox((0, 0.55, -2.74), (2.2, 0.24, 0.2), 0.08), "dark")
add("FtGrille", rbox((0, 0.95, 2.715), (1.0, 0.28, 0.04), 0.03), "dark")
for side in (-1, 1):
    add("FtHeadlight", disc((side * 0.72, 1.0, 2.71), 0.12, 0.04, "z"), "head")
    add("FtTaillight", rbox((side * 0.82, 1.3, -2.71), (0.18, 0.3, 0.04), 0.03), "tail")
    add("FtRearWindow", rbox((side * 0.45, 2.1, -2.71), (0.7, 0.55, 0.03), 0.04), "glass")
# Roues dans leurs passages.
for side in (-1, 1):
    for z in (1.6, -1.5):
        add("FtArch", disc((side * (HALF + 0.003), 0.45, z), 0.5, 0.02, "x"), "dark")
        add("FtWheelTire", disc((side * 0.97, 0.42, z), 0.42, 0.3, "x", 40), "rubber")
        add("FtWheelRim", disc((side * 1.0, 0.42, z), 0.24, 0.3, "x", 32), "chrome")
        add("FtWheelHub", disc((side * 1.12, 0.42, z), 0.07, 0.04, "x", 16), "dark")

scene = trimesh.Scene()
for index, (name, mesh) in enumerate(parts):
    scene.add_geometry(mesh, node_name=f"{name}.{index:03d}", geom_name=f"{name}.{index:03d}")
scene.export(sys.argv[1])
print("faces", sum(len(m.faces) for _, m in parts), "bounds", scene.bounds.tolist())
