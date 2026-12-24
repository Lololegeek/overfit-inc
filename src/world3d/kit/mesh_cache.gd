class_name MeshCache
extends RefCounted
## Partage des maillages et des matériaux entre tous les décors : deux pièces
## de même forme et de même taille utilisent le même maillage, deux pièces de
## même couleur le même matériau. Moins de mémoire et de changements d'état,
## ce qui compte sur téléphone.

static var _meshes: Dictionary[String, Mesh] = {}
static var _materials: Dictionary[String, StandardMaterial3D] = {}


static func mesh(shape: StringName, size: Vector3) -> Mesh:
	var key: String = "%s:%.3f:%.3f:%.3f" % [shape, size.x, size.y, size.z]
	if _meshes.has(key):
		return _meshes[key]
	var result: Mesh
	match shape:
		&"cylinder", &"cone":
			var cylinder: CylinderMesh = CylinderMesh.new()
			cylinder.top_radius = size.x * 0.5 if shape == &"cylinder" else 0.0
			cylinder.bottom_radius = size.x * 0.5
			cylinder.height = size.y
			cylinder.radial_segments = 16 if size.x > 0.6 else 10
			cylinder.rings = 1
			result = cylinder
		&"sphere":
			var sphere: SphereMesh = SphereMesh.new()
			sphere.radius = size.x * 0.5
			sphere.height = size.x
			sphere.radial_segments = 14
			sphere.rings = 7
			result = sphere
		_:
			var box: BoxMesh = BoxMesh.new()
			box.size = size
			result = box
	_meshes[key] = result
	return result


## Version lisse pour les petits objets vus de près (gadgets, robots) :
## plus de segments, sphère et gélule étirées en hauteur (`size.y`). Une
## profondeur différente (`size.z`) se fait par l'échelle de l'instance.
## `light` : moins de segments, pour les objets vus de loin (robots de la rue).
static func smooth(shape: StringName, size: Vector3, light: bool = false) -> Mesh:
	var key: String = "smooth:%s:%.3f:%.3f:%s" % [shape, size.x, size.y, light]
	if _meshes.has(key):
		return _meshes[key]
	var result: Mesh
	match shape:
		&"cylinder", &"cone":
			var cylinder: CylinderMesh = CylinderMesh.new()
			cylinder.top_radius = size.x * 0.5 if shape == &"cylinder" else 0.0
			cylinder.bottom_radius = size.x * 0.5
			cylinder.height = size.y
			cylinder.radial_segments = 12 if light else 32
			cylinder.rings = 1
			result = cylinder
		&"sphere":
			var sphere: SphereMesh = SphereMesh.new()
			sphere.radius = size.x * 0.5
			sphere.height = size.y
			sphere.radial_segments = 12 if light else 32
			sphere.rings = 6 if light else 16
			result = sphere
		&"capsule":
			var capsule: CapsuleMesh = CapsuleMesh.new()
			capsule.radius = size.x * 0.5
			capsule.height = maxf(size.y, size.x)
			capsule.radial_segments = 10 if light else 24
			capsule.rings = 3 if light else 6
			result = capsule
		_:
			result = mesh(shape, size)
	_meshes[key] = result
	return result


static func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s:%.2f" % [color.to_html(), emission]
	if _materials.has(key):
		return _materials[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	_materials[key] = mat
	return mat
