class_name FenceBatch
extends RefCounted
## Muret de pierre surmonté d'une grille en fer (barreaux, lisses, piliers),
## le long de segments droits. Le muret est un bloc texturé par segment ; tous
## les barreaux et piliers tiennent dans un seul maillage (BoxBatch).

const WALL_HEIGHT: float = 0.55
const WALL_DEPTH: float = 0.38
const RAIL_HEIGHT: float = 1.05
const BAR_STEP: float = 0.14
const BAR_SIZE: float = 0.024
const PILLAR_STEP: float = 6.0
const PILLAR_SIZE: Vector3 = Vector3(0.5, 0.95, 0.5)
const STONE: Color = Color(0.84, 0.8, 0.72)
const IRON: Color = Color(0.09, 0.1, 0.1)

var _runs: Array[Array] = []


## Ajoute un segment de clôture de `from` à `to` (au sol).
func add_run(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) > 0.5:
		_runs.append([from, to])


func run_count() -> int:
	return _runs.size()


func build(parent: Node3D) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Fences"
	parent.add_child(root)
	var iron: BoxBatch = BoxBatch.new()
	var pillars: BoxBatch = BoxBatch.new()
	for run: Array in _runs:
		var from: Vector3 = run[0]
		var to: Vector3 = run[1]
		var length: float = from.distance_to(to)
		var direction: Vector3 = (to - from) / length
		var basis: Basis = Basis(Vector3.UP, atan2(direction.x, direction.z) - PI * 0.5)
		var middle: Vector3 = (from + to) * 0.5
		var wall: MeshInstance3D = SceneKit.surface_block(root, Vector3(length, WALL_HEIGHT, WALL_DEPTH), Vector3.ZERO,
				&"concrete", STONE, false)
		wall.transform = Transform3D(basis, middle + Vector3(0, WALL_HEIGHT * 0.5, 0))
		var top: float = WALL_HEIGHT + RAIL_HEIGHT
		for rail_y: float in [WALL_HEIGHT + 0.12, top - 0.08]:
			iron.add(Transform3D(basis, middle + Vector3(0, rail_y, 0)), Vector3(length, 0.035, 0.035), IRON)
		var bars: int = floori(length / BAR_STEP)
		for index: int in bars:
			var at: Vector3 = from + direction * (float(index) + 0.5) * (length / float(bars))
			iron.add(Transform3D(basis, at + Vector3(0, WALL_HEIGHT + RAIL_HEIGHT * 0.5, 0)),
					Vector3(BAR_SIZE, RAIL_HEIGHT, BAR_SIZE), IRON)
		var posts: int = maxi(1, roundi(length / PILLAR_STEP))
		for index: int in posts + 1:
			var at: Vector3 = from + direction * float(index) * (length / float(posts))
			pillars.add(Transform3D(basis, at + Vector3(0, WALL_HEIGHT + PILLAR_SIZE.y * 0.5, 0)), PILLAR_SIZE, STONE)
	for pair: Array in [["Railings", iron, _iron_material()], ["Pillars", pillars, SurfaceLibrary.vertex_tinted(&"concrete")]]:
		var batch: BoxBatch = pair[1]
		if batch.is_empty():
			continue
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.name = pair[0]
		instance.mesh = batch.commit()
		instance.material_override = pair[2]
		root.add_child(instance)
	return root


static func _iron_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = 0.6
	mat.roughness = 0.45
	return mat
