"""Atelier Blender d'Overfit Inc. : briques communes des modèles faits main.

On écrit chaque modèle dans le repère de Godot (x à droite, y en haut, face avant
vers +z, 1 unité = 1 m) ; la conversion vers Blender se fait ici. Les arêtes sont
biseautées et les normales pondérées par la surface des faces : les grands plats
restent plats et les arêtes accrochent la lumière.

Les matériaux ne portent qu'un nom (« OF_wood », « Paint_fabric »...) : le jeu les
remplace par les siens (`src/world3d/kit/prop_materials.gd`), partagés entre tous
les décors. La couleur d'une pièce est dans la couleur de ses sommets, si bien
qu'un modèle entier tient en quelques appels de dessin.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bpy  # doit précéder bmesh, fourni par le module bpy
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[3]
SCANS = ROOT / "art" / "_downloads" / "models"
AO_REACH = 0.3
AO_RAYS = 24
FONT = ROOT / "assets" / "fonts" / "InterDisplay-Black.otf"
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
AXES = {"x": (0, 0, -90), "y": (0, 0, 0), "z": (90, 0, 0)}
_font_cache: dict = {}


def rgb(code: str) -> tuple:
    """Couleur « #rrggbb » gardée en sRGB (le matériau du jeu la lit ainsi)."""
    code = code.lstrip("#")
    return tuple(int(code[i:i + 2], 16) / 255.0 for i in (0, 2, 4)) + (1.0,)


def shade(code: str, factor: float) -> str:
    """Même couleur, plus claire (> 1) ou plus sombre (< 1)."""
    values = [min(255, max(0, round(c * 255 * factor))) for c in rgb(code)[:3]]
    return "#%02x%02x%02x" % tuple(values)


def rotation(degrees) -> Matrix:
    """Rotation d'Euler à la Godot (ordre YXZ)."""
    x, y, z = (math.radians(a) for a in degrees)
    return Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X") @ Matrix.Rotation(z, 4, "Z")


def smooth_path(points, steps: int = 6, closed: bool = False) -> list:
    """Courbe de Catmull-Rom passant par les points."""
    pts = [Vector(p) for p in points]
    count = len(pts)
    result = []
    spans = count if closed else count - 1
    for i in range(spans):
        if closed:
            p0, p1, p2, p3 = (pts[(i + k) % count] for k in (-1, 0, 1, 2))
        else:
            p1, p2 = pts[i], pts[i + 1]
            p0 = pts[i - 1] if i > 0 else p1 * 2 - p2
            p3 = pts[i + 2] if i + 2 < count else p2 * 2 - p1
        for s in range(steps):
            t = s / steps
            result.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                 + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    if not closed:
        result.append(pts[-1])
    return result


class Model:
    """Un modèle en cours : un maillage par matériau, exporté en un seul glb."""

    def __init__(self, name: str, seed: int = 7) -> None:
        self.name = name
        self.meshes: dict[str, bmesh.types.BMesh] = {}
        self.random = random.Random(seed)
        self.scans: list = []
        self.texture_size = 512
        self.grounded = True
        # Ombrage de contact : portée (m), force et nombre de rayons ; `None` : réglage courant.
        self.shade_reach: float | None = None
        self.shade_force = 0.62
        self.shade_rays = AO_RAYS
        self.stack = [Matrix.Identity(4)]

    # --- Placement d'un groupe de pièces ---------------------------------------

    def push(self, at=(0, 0, 0), rot=(0, 0, 0), scale: float = 1.0) -> "Model":
        self.stack.append(self.stack[-1] @ Matrix.Translation(at) @ rotation(rot) @ Matrix.Scale(scale, 4))
        return self

    def __enter__(self) -> "Model":
        return self

    def __exit__(self, *_args) -> None:
        self.stack.pop()

    # --- Ajout d'une pièce ------------------------------------------------------

    def add(self, bm, mat: str, color: str, at=(0, 0, 0), rot=(0, 0, 0), grain: str = "x",
            sharp: float = 38.0, uvs=None) -> None:
        """Verse une pièce dans le maillage de son matériau : UV en mètres,
        couleur de sommets, arêtes vives au-delà de `sharp` degrés."""
        bm.normal_update()
        uv = bm.loops.layers.uv.verify()
        layer = bm.loops.layers.float_color.get("Col") or bm.loops.layers.float_color.new("Col")
        shift = (self.random.random(), self.random.random())
        paint = rgb(color)
        limit = math.radians(sharp)
        for edge in bm.edges:
            edge.smooth = not edge.is_boundary and (len(edge.link_faces) != 2 or edge.calc_face_angle(0.0) < limit)
        for face in bm.faces:
            face.smooth = True
            n = face.normal
            axis = max(range(3), key=lambda k: abs(n[k]))
            for loop in face.loops:
                p = loop.vert.co
                u, v = ((p.z, p.y), (p.x, p.z), (p.x, p.y))[axis]
                # Le fil du bois suit v : on tourne la face si le fil demandé est sur u.
                if grain == (("z", "x", "x")[axis]):
                    u, v = v, u
                loop[uv].uv = (u + shift[0], v + shift[1])
                loop[layer] = paint
            if uvs is not None:
                for loop, pair in zip(face.loops, uvs):
                    loop[uv].uv = pair
        placed = self.stack[-1] @ Matrix.Translation(at) @ rotation(rot)
        bm.transform(TO_BLENDER @ placed)
        if placed.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        temp = bpy.data.meshes.new("piece")
        bm.to_mesh(temp)
        bm.free()
        target = self.meshes.setdefault(mat, bmesh.new())
        target.from_mesh(temp)
        bpy.data.meshes.remove(temp)

    # --- Formes -------------------------------------------------------------------

    def box(self, size, at, mat: str = "OF_matte", color: str = "#ffffff", r: float = 0.006, rot=(0, 0, 0),
            seg: int = 2, grain: str = "x", taper: float = 1.0) -> None:
        """Boîte aux arêtes arrondies ; `taper` rétrécit le haut."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            k = taper if v.co.y > 0 else 1.0
            v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1], v.co.z * size[2] * k))
        r = min(r, min(size) * 0.49)
        if r > 0.0004:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r, offset_type="OFFSET", segments=seg, profile=0.5,
                            affect="EDGES", clamp_overlap=True)
        self.add(bm, mat, color, at, rot, grain, sharp=60.0)

    def cushion(self, size, at, mat: str = "OF_fabric", color: str = "#ffffff", rot=(0, 0, 0), puff: float = 0.35,
                n: int = 8, square: float = 5.0) -> None:
        """Coussin : boîte gonflée (superellipsoïde), plus bombée si `puff` monte."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2.0)
        bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=n, use_grid_fill=True)
        for v in bm.verts:
            x, y, z = v.co
            length = (abs(x) ** square + abs(y) ** square + abs(z) ** square) ** (1.0 / square)
            q = Vector((x, y, z)) / length
            swell = 1.0 - puff * (max(abs(q.x), abs(q.z)) ** 3) if abs(size[1]) <= min(size[0], size[2]) else 1.0
            v.co = Vector((q.x * size[0] * 0.5, q.y * size[1] * 0.5 * swell, q.z * size[2] * 0.5))
        self.add(bm, mat, color, at, rot, sharp=180.0)

    def cyl(self, r: float, h: float, at, mat: str = "OF_matte", color: str = "#ffffff", axis: str = "y",
            r2: float | None = None, bevel: float = 0.003, seg: int = 24, rot=None, caps: bool = True) -> None:
        """Cylindre ou tronc de cône (`r2` : rayon du haut), centré."""
        top = r if r2 is None else r2
        b = min(bevel, h * 0.3, max(r, top) * 0.5)
        profile = []
        if caps:
            profile.append((0.0, -h / 2))
        if b > 0:
            profile += [(max(r - b, 0.0), -h / 2), (r, -h / 2 + b), (top, h / 2 - b), (max(top - b, 0.0), h / 2)]
        else:
            profile += [(r, -h / 2), (top, h / 2)]
        if caps:
            profile.append((0.0, h / 2))
        self.lathe(profile, at, mat, color, seg=seg, rot=rot if rot is not None else AXES[axis])

    def lathe(self, profile, at=(0, 0, 0), mat: str = "OF_matte", color: str = "#ffffff", seg: int = 32,
              rot=(0, 0, 0), sharp: float = 38.0, wave=None) -> None:
        """Pièce tournée autour de Y : profil [(rayon, hauteur)] de bas en haut."""
        bm = bmesh.new()
        rings = []
        for r, y in profile:
            if r <= 1e-6:
                rings.append([bm.verts.new((0, y, 0))])
                continue
            ring = []
            for k in range(seg):
                a = 2 * math.pi * k / seg
                rr = r * (wave(a, y) if wave else 1.0)
                ring.append(bm.verts.new((rr * math.cos(a), y, -rr * math.sin(a))))
            rings.append(ring)
        for low, high in zip(rings, rings[1:]):
            for k in range(seg):
                j = (k + 1) % seg
                if len(low) == 1 and len(high) == 1:
                    break
                if len(low) == 1:
                    bm.faces.new((low[0], high[j], high[k]))
                elif len(high) == 1:
                    bm.faces.new((low[k], low[j], high[0]))
                else:
                    bm.faces.new((low[k], low[j], high[j], high[k]))
        self.add(bm, mat, color, at, rot, "y", sharp)

    def ball(self, size, at, mat: str = "OF_matte", color: str = "#ffffff", rot=(0, 0, 0), seg: int = 20,
             deform=None) -> None:
        """Ellipsoïde ; `size` est un rayon ou trois diamètres."""
        if not isinstance(size, (tuple, list)):
            size = (size * 2,) * 3
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg // 2), radius=0.5)
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(-90), 3, "X"))
        for v in bm.verts:
            p = deform(v.co.copy()) if deform else v.co
            v.co = Vector((p.x * size[0], p.y * size[1], p.z * size[2]))
        self.add(bm, mat, color, at, rot, sharp=180.0)

    def torus(self, major: float, minor: float, at, mat: str = "OF_matte", color: str = "#ffffff", axis: str = "y",
              seg: int = 32, ring: int = 10, rot=None, arc: float = 360.0) -> None:
        """Anneau, ou arc d'anneau de `arc` degrés."""
        bm = bmesh.new()
        full = arc >= 359.9
        spans = seg if full else seg + 1
        rows = []
        for i in range(spans):
            a = math.radians(arc) * i / seg
            rows.append([bm.verts.new(((major + minor * math.cos(b)) * math.cos(a), minor * math.sin(b),
                                       -(major + minor * math.cos(b)) * math.sin(a)))
                         for b in (2 * math.pi * k / ring for k in range(ring))])
        for i in range(seg):
            low, high = rows[i], rows[(i + 1) % spans]
            for k in range(ring):
                j = (k + 1) % ring
                bm.faces.new((low[k], high[k], high[j], low[j]))
        if not full:
            bm.faces.new(rows[0])
            bm.faces.new(list(reversed(rows[-1])))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.add(bm, mat, color, at, rot if rot is not None else AXES[axis], sharp=70.0)

    def tube(self, points, r: float, mat: str = "OF_metal", color: str = "#ffffff", seg: int = 10, smooth: int = 0,
             closed: bool = False, at=(0, 0, 0), rot=(0, 0, 0), r_end: float | None = None, caps: bool = True) -> None:
        """Tube le long d'un chemin, coudes arrondis si `smooth` > 0."""
        path = smooth_path(points, smooth, closed) if smooth else [Vector(p) for p in points]
        bm = bmesh.new()
        count = len(path)
        rows = []
        normal = None
        for i, p in enumerate(path):
            before = path[(i - 1) % count] if closed or i > 0 else p
            after = path[(i + 1) % count] if closed or i < count - 1 else p
            tangent = (after - before).normalized()
            if normal is None:
                normal = tangent.orthogonal().normalized()
            else:
                normal = (normal - tangent * normal.dot(tangent)).normalized()
            side = tangent.cross(normal)
            radius = r if r_end is None else r + (r_end - r) * i / max(1, count - 1)
            stretch = 1.0
            if 0 < i < count - 1 and not smooth:
                stretch = 1.0 / max(0.5, math.cos((after - p).angle(p - before, 0.0) / 2))
            rows.append([bm.verts.new(p + (normal * math.cos(a) + side * math.sin(a)) * radius * min(stretch, 1.3))
                         for a in (2 * math.pi * k / seg for k in range(seg))])
        for i in range(count if closed else count - 1):
            low, high = rows[i], rows[(i + 1) % count]
            for k in range(seg):
                j = (k + 1) % seg
                bm.faces.new((low[k], low[j], high[j], high[k]))
        if not closed and caps:
            bm.faces.new(list(reversed(rows[0])))
            bm.faces.new(rows[-1])
        self.add(bm, mat, color, at, rot, sharp=60.0)

    def extrude(self, outline, width: float, at=(0, 0, 0), mat: str = "OF_matte", color: str = "#ffffff",
                r: float = 0.004, rot=(0, 0, 0), seg: int = 2, grain: str = "x", sharp: float = 40.0) -> None:
        """Contour [(x, y)] épaissi de `width` le long de z, centré, arêtes adoucies."""
        bm = bmesh.new()
        front = [bm.verts.new((x, y, width / 2)) for x, y in outline]
        back = [bm.verts.new((x, y, -width / 2)) for x, y in outline]
        caps = [bm.faces.new(front), bm.faces.new(list(reversed(back)))]
        count = len(outline)
        for i in range(count):
            j = (i + 1) % count
            bm.faces.new((front[i], back[i], back[j], front[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if r > 0.0004:
            rim = [e for e in bm.edges if any(f in caps for f in e.link_faces)]
            bmesh.ops.bevel(bm, geom=rim, offset=min(r, width * 0.45), segments=seg, profile=0.5, affect="EDGES",
                            clamp_overlap=True)
        self.add(bm, mat, color, at, rot, grain, sharp)

    def side(self, outline, width: float, at=(0, 0, 0), **options) -> None:
        """Profil vu de côté [(z, y)], épaissi selon x."""
        self.extrude([(-z, y) for z, y in outline], width, at, rot=(0, 90, 0), **options)

    def loft(self, sections, at=(0, 0, 0), mat: str = "OF_matte", color: str = "#ffffff", rot=(0, 0, 0),
             caps: bool = True, sharp: float = 40.0) -> None:
        """Peau tendue entre des contours fermés de même nombre de points (x, y, z)."""
        bm = bmesh.new()
        rows = [[bm.verts.new(p) for p in section] for section in sections]
        count = len(rows[0])
        for low, high in zip(rows, rows[1:]):
            for k in range(count):
                j = (k + 1) % count
                bm.faces.new((low[k], low[j], high[j], high[k]))
        if caps:
            bm.faces.new(list(reversed(rows[0])))
            bm.faces.new(rows[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.add(bm, mat, color, at, rot, sharp=sharp)

    def sheet(self, rows, mat: str = "OF_matte", color: str = "#ffffff", facing=(0, 0, 1), level: int = 2, thick: float = 0.0,
              creases=(), closed: bool = False, at=(0, 0, 0), rot=(0, 0, 0)) -> None:
        """Surface lisse tendue sur un filet de points (lignes de même longueur), par
        subdivision. `creases` : lignes qui gardent une arête nette ; `facing` : côté visible."""
        bm = bmesh.new()
        grid = [[bm.verts.new(p) for p in row] for row in rows]
        width = len(grid[0])
        for low, high in zip(grid, grid[1:]):
            for k in range(width if closed else width - 1):
                j = (k + 1) % width
                bm.faces.new((low[k], low[j], high[j], high[k]))
        layer = bm.edges.layers.float.new("crease_edge")
        for index in creases:
            row = set(grid[index])
            for edge in bm.edges:
                if edge.verts[0] in row and edge.verts[1] in row:
                    edge[layer] = 1.0
        mesh = bpy.data.meshes.new("sheet")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("sheet", mesh)
        bpy.context.scene.collection.objects.link(obj)
        smooth = obj.modifiers.new("Smooth", "SUBSURF")
        smooth.levels = level
        smooth.boundary_smooth = "PRESERVE_CORNERS"
        if thick > 0.0:
            solid = obj.modifiers.new("Solid", "SOLIDIFY")
            solid.thickness = thick
            solid.offset = 0.0
        done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        bm = bmesh.new()
        bm.from_mesh(done)
        for name in list(bm.edges.layers.float.keys()):
            bm.edges.layers.float.remove(bm.edges.layers.float[name])
        bpy.data.objects.remove(obj)
        bm.normal_update()
        if thick <= 0.0:
            want = Vector(facing)
            if want.length < 0.5:
                # Tube ou volume fermé : la peau regarde dehors.
                bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            elif sum(f.normal.dot(want) * f.calc_area() for f in bm.faces) < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
        self.add(bm, mat, color, at, rot, sharp=55.0)

    def pad(self, size, at, mat: str = "OF_leather", color: str = "#ffffff", rot=(0, 0, 0), n: int = 12, square: float = 6.0,
            shape=None) -> None:
        """Mousse gainée : boîte très arrondie, déformée par `shape(x, y, z)` (coordonnées
        entre -1 et 1) qui renvoie un décalage en mètres."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2.0)
        bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=n, use_grid_fill=True)
        for v in bm.verts:
            x, y, z = v.co
            length = (abs(x) ** square + abs(y) ** square + abs(z) ** square) ** (1.0 / square)
            q = Vector((x, y, z)) / length
            v.co = Vector((q.x * size[0] * 0.5, q.y * size[1] * 0.5, q.z * size[2] * 0.5))
            if shape is not None:
                v.co += Vector(shape(q.x, q.y, q.z))
        self.add(bm, mat, color, at, rot, sharp=180.0)

    def stitches(self, points, color: str = "#8f7ae8", step: float = 0.0085, length: float = 0.0052, r: float = 0.0009,
                 smooth: int = 6) -> None:
        """Couture : un point de fil tous les `step` mètres le long du chemin."""
        path = smooth_path(points, smooth) if smooth else [Vector(p) for p in points]
        left = step * 0.5
        for a, b in zip(path, path[1:]):
            span = (b - a).length
            if span < 1e-6:
                continue
            ahead = (b - a) / span
            while left <= span:
                middle = a + ahead * left
                self.tube([middle - ahead * length * 0.5, middle + ahead * length * 0.5], r, "OF_fabric", color, seg=3, caps=False)
                left += step
            left -= span

    def grid(self, width: float, depth: float, height, at=(0, 0, 0), mat: str = "OF_fabric", color: str = "#ffffff",
             n: int = 16, thickness: float = 0.0, rot=(0, 0, 0)) -> None:
        """Nappe de tissu : hauteur donnée par `height(u, v)`, u et v entre -1 et 1."""
        bm = bmesh.new()
        rows = [[bm.verts.new((width / 2 * u, height(u, v), depth / 2 * v))
                 for u in (2 * i / n - 1 for i in range(n + 1))] for v in (2 * j / n - 1 for j in range(n + 1))]
        for j in range(n):
            for i in range(n):
                bm.faces.new((rows[j][i], rows[j + 1][i], rows[j + 1][i + 1], rows[j][i + 1]))
        if thickness > 0.0:
            bm.normal_update()
            bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=thickness)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.add(bm, mat, color, at, rot, sharp=50.0)

    def text(self, body: str, size: float, at, mat: str = "OF_satin", color: str = "#ffffff", rot=(0, 0, 0),
             depth: float = 0.002) -> None:
        """Lettres en relief, centrées, lisibles depuis +z."""
        curve = bpy.data.curves.new("text", "FONT")
        if "font" not in _font_cache or _font_cache["font"].name not in bpy.data.fonts:
            _font_cache["font"] = bpy.data.fonts.load(str(FONT))
        curve.font = _font_cache["font"]
        curve.body = body
        curve.size = size
        curve.align_x = "CENTER"
        curve.align_y = "CENTER"
        flat = depth < 0.001  # encre ou marquage : une seule face, trois fois moins de triangles
        curve.extrude = 0.0 if flat else depth
        curve.resolution_u = 5 if size >= 0.12 else 3 if size >= 0.05 else 2 if size >= 0.026 else 1
        obj = bpy.data.objects.new("text", curve)
        bpy.context.scene.collection.objects.link(obj)
        mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        for layer in list(bm.loops.layers.uv):
            bm.loops.layers.uv.remove(layer)
        if flat:
            bmesh.ops.translate(bm, vec=(0, 0, depth), verts=bm.verts)
            for face in bm.faces:
                if face.normal.z < 0:
                    face.normal_flip()
        bpy.data.objects.remove(obj)
        self.add(bm, mat, color, at, rot, sharp=30.0)

    # --- Scans Poly Haven (CC0) ---------------------------------------------------------

    def scan(self, asset: str, at=(0, 0, 0), rot=(0, 0, 0), scale: float = 1.0, size=None, keep=None, drop=None,
             tris: int = 6000, paint: str = "", light: float = 0.8, center: bool = True) -> Vector:
        """Pose un modèle scanné (cache `art/_downloads`), au sol et centré sur `at`.

        `size` (x, y, z) force ses dimensions, 0 garde la proportion ; `keep` / `drop`
        filtrent les objets d'un pack ; `paint` en fait une surface teintée par la
        pose. Renvoie la taille obtenue."""
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(next((SCANS / asset).glob("*.gltf"))))
        objects = []
        for obj in [o for o in bpy.data.objects if o not in before]:
            wanted = obj.type == "MESH" and (keep is None or any(k in obj.name for k in keep)) \
                and not (drop and any(d in obj.name for d in drop))
            if wanted:
                obj.data = obj.data.copy()
                obj.data.transform(TO_BLENDER.inverted() @ obj.matrix_world)
                objects.append(obj)
        for obj in objects:
            obj.parent = None
            obj.matrix_world = Matrix.Identity(4)
        for obj in [o for o in bpy.data.objects if o not in before and o not in objects]:
            bpy.data.objects.remove(obj)
        corners = [v.co for o in objects for v in o.data.vertices]
        low = Vector(tuple(min(c[k] for c in corners) for k in range(3)))
        high = Vector(tuple(max(c[k] for c in corners) for k in range(3)))
        span = high - low
        factors = [scale] * 3
        if size is not None:
            known = [size[k] / span[k] for k in range(3) if size[k]]
            factors = [size[k] / span[k] if size[k] else sum(known) / len(known) for k in range(3)]
        middle = Vector(((low.x + high.x) / 2, low.y, (low.z + high.z) / 2)) if center else Vector((0, 0, 0))
        placed = TO_BLENDER @ self.stack[-1] @ Matrix.Translation(at) @ rotation(rot) \
            @ Matrix.Diagonal((*factors, 1)) @ Matrix.Translation(-middle)
        total = sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons)
        for obj in objects:
            if total > tris:
                modifier = obj.modifiers.new("Decimate", "DECIMATE")
                modifier.ratio = tris / total
                bpy.context.view_layer.objects.active = obj
                bpy.ops.object.modifier_apply(modifier=modifier.name)
            obj.data.transform(placed)
            if placed.determinant() < 0:
                obj.data.flip_normals()
            if paint:
                _paint_scan(obj, paint, light)
            self.scans.append(obj)
        return Vector(tuple(span[k] * factors[k] for k in range(3)))

    def person(self, name: str, turns: dict, at, scale: float, mat: str, color: str, skip=()) -> Vector:
        """Fige un personnage du jeu dans une pose : `turns` = os → (axe Blender,
        degrés). Renvoie la position de sa main droite."""
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(ROOT / "assets/models/people" / (name + ".glb")))
        fresh = [o for o in bpy.data.objects if o not in before]
        rig = next(o for o in fresh if o.type == "ARMATURE")
        rig.animation_data_clear()
        for bone in rig.pose.bones:
            bone.matrix_basis = Matrix.Identity(4)
        bpy.context.view_layer.update()
        for bone_name, (axis, angle) in turns.items():
            bone = rig.pose.bones[bone_name]
            pivot = Matrix.Translation(bone.head)
            inverse = rig.matrix_world.to_3x3().inverted()
            bone.matrix = pivot @ Matrix.Rotation(math.radians(angle), 4, inverse @ Vector(axis)) @ pivot.inverted() @ bone.matrix
            bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        for obj in fresh:
            if obj.type == "MESH" and obj.name.split(".")[0] not in skip:
                bm = bmesh.new()
                bm.from_mesh(obj.evaluated_get(graph).to_mesh())
                bm.transform(TO_BLENDER.inverted() @ obj.matrix_world)
                for layers in (bm.loops.layers.uv, bm.loops.layers.float_color, bm.loops.layers.color,
                               bm.verts.layers.float_color, bm.verts.layers.color, bm.verts.layers.deform):
                    while len(layers):  # retirer une couche périme les autres références
                        layers.remove(layers.values()[0])
                bmesh.ops.scale(bm, vec=(scale,) * 3, verts=bm.verts)
                self.add(bm, mat, color, at, sharp=60.0)
        hand = TO_BLENDER.inverted() @ rig.matrix_world @ rig.pose.bones["hand_r"].tail
        for obj in fresh:
            bpy.data.objects.remove(obj)
        return Vector(at) + hand * scale

    # --- Petits détails répétés -----------------------------------------------------

    def screws(self, places, r: float = 0.004, axis: str = "z", color: str = "#9aa0a8") -> None:
        for place in places:
            self.cyl(r, r * 0.8, place, "OF_metal", color, axis=axis, bevel=r * 0.3, seg=8)

    def tile(self, width: float, height: float, at, mat: str = "OF_matte", color: str = "#ffffff", rot=(0, 0, 0)) -> None:
        """Simple rectangle tourné vers +z : marquage, fente ou voyant (2 triangles)."""
        bm = bmesh.new()
        x, y = width / 2, height / 2
        bm.faces.new([bm.verts.new(p) for p in ((-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0))])
        whole = mat.startswith("Screen")  # image affichée en entier : UV de 0 à 1
        self.add(bm, mat, color, at, rot, sharp=180.0, uvs=((0, 0), (1, 0), (1, 1), (0, 1)) if whole else None)

    def vents(self, width: float, height: float, at, count: int, color: str = "#0b0c0e", rot=(0, 0, 0),
              vertical: bool = False) -> None:
        """Rangée de fentes d'aération sombres, posées sur une face vers +z."""
        with self.push(at, rot):
            for k in range(count):
                t = (k + 0.5) / count - 0.5
                if vertical:
                    self.tile(width / count * 0.5, height, (t * width, 0, 0.0015), "OF_matte", color)
                else:
                    self.tile(width, height / count * 0.5, (0, t * height, 0.0015), "OF_matte", color)

    def led(self, at, color: str = "#3ddc84", size: float = 0.006) -> None:
        self.tile(size, size, (at[0], at[1], at[2] + 0.0015), "OF_glow", color)

    # --- Export ------------------------------------------------------------------------

    def triangles(self) -> int:
        return sum(len(f.verts) - 2 for bm in self.meshes.values() for f in bm.faces)

    def export(self, folder: Path) -> str:
        """Un objet « Body » (une surface par matériau) et un objet par peinture :
        une pièce teintée doit garder une seule surface pour les rangées."""
        total = self.triangles() + sum(len(p.vertices) - 2 for o in self.scans for p in o.data.polygons)
        self._shade_contacts()
        objects = self._joined_scans()
        plain = {m: b for m, b in self.meshes.items() if not m.startswith("Paint")}
        groups = ([("Body", plain)] if plain else []) + [(m, {m: b}) for m, b in self.meshes.items() if m.startswith("Paint")]
        for name, parts in groups:
            merged = bmesh.new()
            mesh = bpy.data.meshes.new(name)
            for index, (mat, bm) in enumerate(parts.items()):
                for face in bm.faces:
                    face.material_index = index
                temp = bpy.data.meshes.new("temp")
                bm.to_mesh(temp)
                merged.from_mesh(temp)
                bpy.data.meshes.remove(temp)
                mesh.materials.append(_material(mat))
            merged.to_mesh(mesh)
            merged.free()
            obj = bpy.data.objects.new("%s_%s" % (self.name, name), mesh)
            bpy.context.scene.collection.objects.link(obj)
            mesh.color_attributes.active_color = mesh.color_attributes["Col"]
            mesh.color_attributes.render_color_index = 0
            modifier = obj.modifiers.new("Normals", "WEIGHTED_NORMAL")
            modifier.keep_sharp = True
            modifier.weight = 100
            objects.append(obj)
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        materials = len({m.name for o in objects for m in o.data.materials if m})
        folder.mkdir(parents=True, exist_ok=True)
        path = folder / (self.name + ".glb")
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_apply=True,
                                  export_yup=True, export_animations=False, export_vertex_color="ACTIVE",
                                  export_all_vertex_colors=False, export_active_vertex_color_when_no_material=False,
                                  export_image_format="JPEG", export_jpeg_quality=85)
        for obj in objects:
            bpy.data.objects.remove(obj)
        for bm in self.meshes.values():
            bm.free()
        self.meshes = {}
        return "%-20s %6d triangles, %d matériaux, %d Ko" % (self.name, total, materials, path.stat().st_size // 1024)


    def _joined_scans(self) -> list:
        """Un objet par matériau scanné, textures ramenées à `texture_size`."""
        groups: dict = {}
        for obj in self.scans:
            material = obj.data.materials[0] if obj.data.materials else None
            image = _color_image(material)
            key = (image.filepath_raw or image.name, material.name.startswith("Paint")) if image else material
            groups.setdefault(key, []).append(obj)
        result = []
        for objects in groups.values():
            for obj in objects:
                obj.data.materials[0] = objects[0].data.materials[0]
                while obj.data.color_attributes:
                    obj.data.color_attributes.remove(obj.data.color_attributes[0])
                for index, layer in enumerate(obj.data.uv_layers):
                    layer.name = "UVMap" if index == 0 else "UV%d" % index
            bpy.ops.object.select_all(action="DESELECT")
            for obj in objects:
                obj.select_set(True)
            bpy.context.view_layer.objects.active = objects[0]
            if len(objects) > 1:
                bpy.ops.object.join()
            objects[0].name = "%s_Scan%d" % (self.name, len(result))
            result.append(objects[0])
        for obj in result:
            for material in obj.data.materials:
                _shrink(material, self.texture_size)
        return result

    def _shade_contacts(self) -> None:
        """Assombrit la couleur des sommets là où deux pièces se touchent et près
        du sol : l'ombrage de contact reste visible même sans SSAO (web, téléphone)."""
        if not self.meshes:
            return
        points, faces = [], []
        for bm in self.meshes.values():
            bm.verts.index_update()
            start = len(points)
            points += [v.co.copy() for v in bm.verts]
            faces += [[start + v.index for v in f.verts] for f in bm.faces]
        for obj in self.scans:
            start = len(points)
            points += [v.co.copy() for v in obj.data.vertices]
            faces += [[start + i for i in p.vertices] for p in obj.data.polygons]
        if self.grounded:
            start = len(points)
            low = min(p.z for p in points) - 0.002
            points += [Vector(c) for c in ((-50, -50, low), (50, -50, low), (50, 50, low), (-50, 50, low))]
            faces.append([start, start + 1, start + 2, start + 3])
        size = max(max(p[k] for p in points[:-4] or points) - min(p[k] for p in points[:-4] or points) for k in range(3))
        reach = self.shade_reach or min(AO_REACH, size * 0.35)
        tree = BVHTree.FromPolygons(points, faces)
        golden = math.pi * (3 - math.sqrt(5))
        count = self.shade_rays
        rays = [Vector((math.cos(golden * i) * math.sqrt((i + 0.5) / count), math.sin(golden * i)
                        * math.sqrt((i + 0.5) / count), math.sqrt(1 - (i + 0.5) / count))) for i in range(count)]
        for name, bm in self.meshes.items():
            if "glow" in name or "glass" in name.lower():
                continue
            layer = bm.loops.layers.float_color["Col"]
            for vert in bm.verts:
                normal = sum((f.normal * f.calc_area() for f in vert.link_faces), Vector()).normalized()
                if normal.length < 0.5:
                    continue
                turn = Vector((0, 0, 1)).rotation_difference(normal).to_matrix()
                origin = vert.co + normal * (size * 0.0015 + 0.0008 if self.shade_reach is None else 0.0015)
                hidden = 0.0
                for ray in rays:
                    hit = tree.ray_cast(origin, turn @ ray, reach)
                    if hit[0] is not None:
                        hidden += 1.0 - hit[3] / reach
                dark = 1.0 - self.shade_force * (hidden / count)
                for loop in vert.link_loops:
                    c = loop[layer]
                    loop[layer] = (c[0] * dark, c[1] * dark, c[2] * dark, 1.0)


def _nodes(material) -> list:
    return list(material.node_tree.nodes) if material is not None and material.node_tree is not None else []


def _color_image(material):
    for node in _nodes(material):
        if node.type == "BSDF_PRINCIPLED":
            for link in node.inputs["Base Color"].links:
                source = link.from_node
                while source.type != "TEX_IMAGE" and any(i.links for i in source.inputs):
                    source = next(i.links[0].from_node for i in source.inputs if i.links)
                if source.type == "TEX_IMAGE":
                    return source.image
    return None


def _shrink(material, side: int) -> None:
    for node in _nodes(material):
        image = getattr(node, "image", None) if node.type == "TEX_IMAGE" else None
        if image is not None and max(image.size) > side:
            factor = side / max(image.size)
            image.scale(max(1, int(image.size[0] * factor)), max(1, int(image.size[1] * factor)))
            image.pack()


def _paint_scan(obj, name: str, light: float) -> None:
    """Rend un scan teintable : sa couleur devient un gris clair, le jeu la multiplie."""
    import numpy

    for index, material in enumerate(obj.data.materials):
        if not material.name.startswith("Paint"):
            material.name = "Paint_" + name
            image = _color_image(material)
            data = numpy.empty(len(image.pixels), dtype=numpy.float32)
            image.pixels.foreach_get(data)
            data = data.reshape(-1, 4)
            grey = data[:, :3].mean(axis=1)
            grey = numpy.clip(grey * (light / max(0.05, float(numpy.median(grey)))), 0, 1)
            data[:, :3] = grey[:, None]
            image.pixels.foreach_set(data.reshape(-1))
            image.pack()
        obj.data.materials[index] = material


def _material(name: str) -> bpy.types.Material:
    found = bpy.data.materials.get(name)
    return found if found is not None else bpy.data.materials.new(name)
