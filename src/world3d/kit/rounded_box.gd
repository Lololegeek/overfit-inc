class_name RoundedBox
extends RefCounted
## Boîte aux arêtes chanfreinées : six faces, douze biseaux et huit coins.
## Sous la lumière, les biseaux attrapent un reflet et le meuble ne fait plus
## « cube de démo ». 44 triangles au lieu de 12, normales par face.

const AXES: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]


## `bevel` : largeur du chanfrein, plafonnée au tiers de la plus petite cote.
static func build(size: Vector3, bevel: float) -> ArrayMesh:
	var half: Vector3 = size * 0.5
	var b: float = minf(bevel, minf(size.x, minf(size.y, size.z)) / 3.0)
	var inner: Vector3 = half - Vector3(b, b, b)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Faces : rectangle intérieur sur chaque côté.
	for a: int in 3:
		for s: float in [-1.0, 1.0]:
			var u: int = (a + 1) % 3
			var v: int = (a + 2) % 3
			var corners: Array[Vector3] = []
			for cu: float in [-1.0, 1.0]:
				for cv: float in [-1.0, 1.0]:
					var p: Vector3 = Vector3.ZERO
					p[a] = s * half[a]
					p[u] = cu * inner[u]
					p[v] = cv * inner[v]
					corners.append(p)
			_quad(tool, corners[0], corners[1], corners[3], corners[2], AXES[a] * s, size)
	# Biseaux : un par arête, entre deux faces voisines.
	for a1: int in 3:
		for a2: int in range(a1 + 1, 3):
			var a3: int = 3 - a1 - a2
			for s1: float in [-1.0, 1.0]:
				for s2: float in [-1.0, 1.0]:
					var points: Array[Vector3] = []
					for along: float in [-1.0, 1.0]:
						var on_first: Vector3 = Vector3.ZERO
						on_first[a1] = s1 * half[a1]
						on_first[a2] = s2 * inner[a2]
						on_first[a3] = along * inner[a3]
						var on_second: Vector3 = Vector3.ZERO
						on_second[a1] = s1 * inner[a1]
						on_second[a2] = s2 * half[a2]
						on_second[a3] = along * inner[a3]
						points.append(on_first)
						points.append(on_second)
					_quad(tool, points[0], points[1], points[3], points[2], (AXES[a1] * s1 + AXES[a2] * s2).normalized(), size)
	# Coins : un triangle par coin.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var sign: Vector3 = Vector3(sx, sy, sz)
				var p0: Vector3 = Vector3(sx * half.x, sy * inner.y, sz * inner.z)
				var p1: Vector3 = Vector3(sx * inner.x, sy * half.y, sz * inner.z)
				var p2: Vector3 = Vector3(sx * inner.x, sy * inner.y, sz * half.z)
				_triangle(tool, p0, p1, p2, sign.normalized(), size)
	return tool.commit()


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, size: Vector3) -> void:
	_triangle(tool, a, b, c, normal, size)
	_triangle(tool, a, c, d, normal, size)


## Godot dessine la face avant dans le sens des aiguilles d'une montre : on
## remet les sommets dans cet ordre d'après la normale voulue.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, size: Vector3) -> void:
	var points: Array[Vector3] = [a, b, c]
	if (b - a).cross(c - a).dot(normal) > 0.0:
		points = [a, c, b]
	for p: Vector3 in points:
		tool.set_normal(normal)
		tool.set_uv(_uv(p, normal, size))
		tool.add_vertex(p)


static func _uv(p: Vector3, normal: Vector3, size: Vector3) -> Vector2:
	var n: Vector3 = normal.abs()
	if n.x >= n.y and n.x >= n.z:
		return Vector2(p.z / maxf(size.z, 0.001) + 0.5, 0.5 - p.y / maxf(size.y, 0.001))
	if n.y >= n.z:
		return Vector2(p.x / maxf(size.x, 0.001) + 0.5, p.z / maxf(size.z, 0.001) + 0.5)
	return Vector2(p.x / maxf(size.x, 0.001) + 0.5, 0.5 - p.y / maxf(size.y, 0.001))
