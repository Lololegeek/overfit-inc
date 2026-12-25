class_name VrArc
extends Node3D
## La trajectoire de téléportation : une courbe de points lancée depuis la main
## et un anneau au sol, vert si l'on peut s'y tenir.

const STEPS: int = 34
const STEP_SECONDS: float = 0.045
const SPEED: float = 8.5
const FALL: float = 9.8
const MAX_FLAT: float = 10.0
const WALL: int = 1
const GOOD: Color = Color(0.35, 0.95, 0.75)
const BAD: Color = Color(1.0, 0.4, 0.45)
const BODY_RADIUS: float = 0.26

var landing: Vector3 = Vector3.INF
var _dots: MultiMesh = MultiMesh.new()
var _ring: MeshInstance3D = MeshInstance3D.new()
var _ink: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	name = "Arc"
	top_level = true
	visible = false
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.011
	dot.height = 0.022
	dot.radial_segments = 8
	dot.rings = 4
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.mesh = dot
	_dots.instance_count = STEPS
	var line: MultiMeshInstance3D = MultiMeshInstance3D.new()
	line.multimesh = _dots
	line.material_override = _ink
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.custom_aabb = AABB(Vector3.ONE * -200.0, Vector3.ONE * 400.0)
	add_child(line)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.235
	torus.rings = 32
	torus.ring_segments = 6
	_ring.mesh = torus
	_ring.scale.y = 0.35
	_ring.material_override = _ink
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## Lance la courbe et cherche le sol. Vrai si l'arrivée est bonne.
func throw_from(from: Vector3, direction: Vector3, space: PhysicsDirectSpaceState3D, skip: Array[RID]) -> bool:
	visible = true
	landing = Vector3.INF
	var at: Vector3 = from
	var speed: Vector3 = direction * SPEED
	var stop: Vector3 = Vector3.INF
	var hidden: Transform3D = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), from)
	for i: int in STEPS:
		if stop != Vector3.INF:
			_dots.set_instance_transform(i, hidden)
			continue
		_dots.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		var next: Vector3 = at + speed * STEP_SECONDS
		speed.y -= FALL * STEP_SECONDS
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, next, WALL, skip)
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			at = next
			continue
		stop = hit["position"]
		var normal: Vector3 = hit["normal"]
		var flat: Vector3 = stop - from
		flat.y = 0.0
		if normal.y > 0.75 and flat.length() < MAX_FLAT and _has_room(stop, space, skip):
			landing = stop
	_ring.visible = stop != Vector3.INF
	if _ring.visible:
		_ring.global_position = stop + Vector3.UP * 0.02
	_ink.albedo_color = GOOD if landing != Vector3.INF else BAD
	return landing != Vector3.INF


func put_away() -> void:
	visible = false
	landing = Vector3.INF


func _has_room(at: Vector3, space: PhysicsDirectSpaceState3D, skip: Array[RID]) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = BODY_RADIUS
	body.height = 1.6
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.9)
	query.collision_mask = WALL
	query.exclude = skip
	return space.intersect_shape(query, 1).is_empty()
