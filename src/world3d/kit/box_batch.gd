class_name BoxBatch
extends RefCounted
## Regroupe beaucoup de boîtes (chacune avec sa place, sa taille et sa couleur
## de sommet) en un seul maillage : un seul appel de dessin pour tout un
## quartier d'immeubles qui partagent le même revêtement.

const FACES: Array[Array] = [
	[Vector3.RIGHT, Vector3.UP, Vector3.BACK],
	[Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
	[Vector3.UP, Vector3.BACK, Vector3.RIGHT],
	[Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
	[Vector3.BACK, Vector3.UP, Vector3.LEFT],
	[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
]

var _vertices: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _colors: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()


func is_empty() -> bool:
	return _vertices.is_empty()


func box_count() -> int:
	return _vertices.size() / 24


## Ajoute une boîte de taille `size` centrée sur `placement.origin`.
func add(placement: Transform3D, size: Vector3, color: Color) -> void:
	var half: Vector3 = size * 0.5
	for face: Array in FACES:
		var normal: Vector3 = face[0]
		var up: Vector3 = face[1]
		var right: Vector3 = normal.cross(up)
		var center: Vector3 = normal * half
		var u: Vector3 = right * half
		var v: Vector3 = up * half
		var start: int = _vertices.size()
		for corner: Vector3 in [center - u - v, center + u - v, center + u + v, center - u + v]:
			_vertices.append(placement * corner)
			_normals.append((placement.basis * normal).normalized())
			_colors.append(color)
		_indices.append_array(PackedInt32Array([start, start + 1, start + 2, start, start + 2, start + 3]))


func commit() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
