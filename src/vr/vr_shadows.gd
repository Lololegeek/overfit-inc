class_name VrShadows
extends Node3D
## Ombres de contact du casque : pas d'ombre en temps réel (trop chère), mais
## une tache douce sous chaque chose posée au sol, pour qu'elle ne flotte pas.
## Tout tient en deux appels de dessin : les meubles, fixes, et ce qui bouge
## (passants, robots, voiture, objets qu'on lance). Vit dans la zone qu'il ombre.

## Débord de la tache, et hauteur au-dessus du sol (mètres).
const SPREAD: float = 0.16
const LIFT: float = 0.012
const STRENGTH: float = 0.6
## Un objet plus haut que ça (arbre, lampadaire, panneau) ne tache que sous son
## pied, relevé sur ses sommets les plus bas.
const TALL: float = 1.7
const FOOT: float = 0.3
const FOOT_SAMPLES: int = 1500
## Au loin, les taches s'effacent.
const FADE_FROM: float = 26.0
const FADE_TO: float = 40.0
## On n'ombre que ce qui touche le sol, a de l'épaisseur et n'est pas un mur.
const GROUND_LOW: float = -0.12
const GROUND_HIGH: float = 0.3
const MIN_HEIGHT: float = 0.12
## Une dalle (trottoir, chaussée, carrelage) : mince, et large d'au moins ça.
const SLAB_THICK: float = 0.35
const SLAB_SIDE: float = 1.0
const MIN_SIDE: float = 0.12
const MAX_SIDE: float = 6.5
const PERSON: Vector2 = Vector2(0.3, 0.22)
const CAR: Vector2 = Vector2(0.86, 1.85)
const MAX_MOVING: int = 96
## Au-delà, l'ombre d'un objet lancé s'efface.
const FADE_HEIGHT: float = 1.6
## Ce qui bouge n'est suivi que près du joueur.
const NEAR: float = 32.0
const SHADER: String = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
varying vec4 info;
varying vec2 spot;
void vertex() {
	info = INSTANCE_CUSTOM;
	spot = VERTEX.xz * 2.0 * (info.xy + vec2(info.z));
	VERTEX.xz = spot;
}
void fragment() {
	vec2 inside = smoothstep(info.xy + vec2(info.z), max(info.xy - vec2(info.z * 0.35), vec2(0.0)), abs(spot));
	ALBEDO = vec3(0.0);
	ALPHA = inside.x * inside.y * info.w * (1.0 - smoothstep(%f, %f, length(VERTEX)));
}
"""

static var _material: ShaderMaterial = null
static var _feet: Dictionary[Mesh, AABB] = {}
var _still: MultiMeshInstance3D = _instance("Still")
var _moving: MultiMeshInstance3D = _instance("Moving")
## Dessus de chaque dalle : emprise au sol (x, z) et hauteur, repère du monde.
var _slabs: Array[Rect2] = []
var _slab_tops: PackedFloat32Array = PackedFloat32Array()
var _movers: Array[Node3D] = []
## Demi-taille de chaque chose qui bouge (hauteur nulle si son repère est au sol).
var _sizes: Array[Vector3] = []
## Milieu de chaque chose qui bouge, dans son propre repère.
var _centers: Array[Vector3] = []


## Pose les ombres d'une zone meublée.
static func cast(zone: Node3D) -> VrShadows:
	var shadows: VrShadows = VrShadows.new()
	shadows.name = "ContactShadows"
	zone.add_child(shadows)
	shadows._scan(zone)
	return shadows


func still_count() -> int:
	return _still.multimesh.instance_count


func moving_count() -> int:
	return _moving.multimesh.visible_instance_count


func _init() -> void:
	add_child(_still)
	add_child(_moving)
	_moving.multimesh.instance_count = MAX_MOVING
	_moving.multimesh.visible_instance_count = 0


func _enter_tree() -> void:
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer == null:
		return
	var eye: Vector3 = viewer.global_position
	var drawn: int = 0
	for index: int in range(_movers.size() - 1, -1, -1):
		if not is_instance_valid(_movers[index]):
			_movers.remove_at(index)
			_sizes.remove_at(index)
			_centers.remove_at(index)
			continue
		var mover: Node3D = _movers[index]
		if drawn >= MAX_MOVING or not mover.is_visible_in_tree() or mover.global_position.distance_to(eye) > NEAR:
			continue
		var at: Vector3 = mover.global_transform * _centers[index]
		var strength: float = STRENGTH
		if mover is LooseProp or mover is GarageRobot or mover is StreetRobot:
			var floor_y: float = _floor_under(at, mover as CollisionObject3D)
			strength *= clampf(1.0 - (at.y - _sizes[index].y - floor_y) / FADE_HEIGHT, 0.0, 1.0)
			at.y = floor_y
		at.y = _ground_at(at)
		if strength > 0.02:
			var yaw: float = mover.global_basis.get_euler().y
			_put(_moving.multimesh, drawn, Transform3D(Basis(Vector3.UP, yaw), at), Vector2(_sizes[index].x, _sizes[index].z), strength)
			drawn += 1
	_moving.multimesh.visible_instance_count = drawn


## Dessus de la dalle la plus haute sous ce point : les décors sont souvent
## enfoncés de quelques centimètres dans le trottoir.
func _ground_at(at: Vector3) -> float:
	var top: float = at.y
	for index: int in _slabs.size():
		if _slab_tops[index] > top and _slab_tops[index] < at.y + GROUND_HIGH and _slabs[index].has_point(Vector2(at.x, at.z)):
			top = _slab_tops[index]
	return top


func _floor_under(at: Vector3, body: CollisionObject3D) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.1, at + Vector3.DOWN * (FADE_HEIGHT + 1.0), 1)
	if body != null:
		query.exclude = [body.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -INF


# --- Relevé de la zone --------------------------------------------------------------------

func _scan(zone: Node3D) -> void:
	var pieces: Dictionary[Node3D, Array] = {}
	var rows: Array[MultiMeshInstance3D] = []
	var spots: Array[Transform3D] = []
	var halves: Array[Vector2] = []
	for node: Node in zone.find_children("*", "Node3D", true, false):
		_follow(node)
		var item: GeometryInstance3D = node as GeometryInstance3D
		if item == null or item is Label3D or item is GPUParticles3D or _is_moving(item, zone):
			continue
		var row: MultiMeshInstance3D = item as MultiMeshInstance3D
		if row != null:
			rows.append(row)
			continue
		var mesh: MeshInstance3D = item as MeshInstance3D
		if mesh == null or mesh.mesh == null or mesh.skin != null:
			continue
		# Les morceaux d'un même modèle font une seule tache.
		var owner_: Node3D = mesh.get_parent_node_3d()
		if owner_ == null:
			continue
		var world: AABB = mesh.global_transform * mesh.get_aabb()
		if world.size.y < SLAB_THICK and minf(world.size.x, world.size.z) > SLAB_SIDE:
			_slabs.append(Rect2(world.position.x, world.position.z, world.size.x, world.size.z))
			_slab_tops.append(world.end.y)
		if not pieces.has(owner_):
			pieces[owner_] = []
		pieces[owner_].append([mesh.mesh, mesh.transform])
	# Les dalles sont toutes connues : on peut poser les taches dessus.
	for row: MultiMeshInstance3D in rows:
		_scan_row(row, spots, halves)
	for thing: Node3D in pieces:
		_consider(thing.global_transform, _base(pieces[thing]), spots, halves)
	var still: MultiMesh = _still.multimesh
	still.instance_count = spots.size()
	for index: int in spots.size():
		_put(still, index, spots[index], halves[index], STRENGTH)


## Une rangée de copies : une tache par copie. Seul le plus gros morceau compte.
func _scan_row(row: MultiMeshInstance3D, spots: Array[Transform3D], halves: Array[Vector2]) -> void:
	if row.get_index() != 0 or row.multimesh == null or row.multimesh.mesh == null or row.visibility_range_begin > 0.0:
		return
	var pieces: Array = [[row.multimesh.mesh, Transform3D.IDENTITY]]
	for sibling: Node in row.get_parent().get_children():
		var other: MultiMeshInstance3D = sibling as MultiMeshInstance3D
		if other != null and other != row and other.multimesh != null and other.multimesh.mesh != null \
				and other.multimesh.instance_count == row.multimesh.instance_count and row.multimesh.instance_count > 0:
			var shift: Transform3D = row.multimesh.get_instance_transform(0).affine_inverse() * other.multimesh.get_instance_transform(0)
			pieces.append([other.multimesh.mesh, shift])
	var box: AABB = _base(pieces)
	for copy: int in row.multimesh.instance_count:
		_consider(row.global_transform * row.multimesh.get_instance_transform(copy), box, spots, halves)


## Encombrement au sol d'un objet fait de morceaux [maillage, position].
static func _base(pieces: Array) -> AABB:
	var whole: AABB = (pieces[0][1] as Transform3D) * (pieces[0][0] as Mesh).get_aabb()
	for piece: Array in pieces:
		whole = whole.merge((piece[1] as Transform3D) * (piece[0] as Mesh).get_aabb())
	if whole.size.y < TALL:
		return whole
	var foot: AABB = AABB()
	var first: bool = true
	for piece: Array in pieces:
		var frame: Transform3D = piece[1]
		var box: AABB = frame * (piece[0] as Mesh).get_aabb()
		if box.position.y > whole.position.y + FOOT:
			continue
		box = frame * _foot(piece[0] as Mesh)
		foot = box if first else foot.merge(box)
		first = false
	foot.size.y = whole.size.y
	return foot


## Boîte des sommets les plus bas d'un maillage (gardée en mémoire).
static func _foot(mesh: Mesh) -> AABB:
	if _feet.has(mesh):
		return _feet[mesh]
	var box: AABB = mesh.get_aabb()
	if not mesh is PrimitiveMesh:
		var limit: float = box.position.y + FOOT
		var low: AABB = AABB()
		var first: bool = true
		for surface: int in mesh.get_surface_count():
			var points: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for index: int in range(0, points.size(), maxi(1, points.size() / FOOT_SAMPLES)):
				if points[index].y > limit:
					continue
				low = AABB(points[index], Vector3.ZERO) if first else low.expand(points[index])
				first = false
		if not first:
			box = low
	_feet[mesh] = box
	return box


## Ajoute la tache d'un objet s'il est posé au sol.
func _consider(frame: Transform3D, box: AABB, spots: Array[Transform3D], halves: Array[Vector2]) -> void:
	var world: AABB = frame * box
	var low: float = world.position.y - global_position.y
	if low < GROUND_LOW or low > GROUND_HIGH or world.size.y < MIN_HEIGHT:
		return
	var size: Vector3 = box.size * frame.basis.get_scale()
	var upright: bool = absf(frame.basis.y.normalized().y) > 0.95
	var half: Vector2 = (Vector2(size.x, size.z) if upright else Vector2(world.size.x, world.size.z)) * 0.5
	if minf(half.x, half.y) * 2.0 < MIN_SIDE or maxf(half.x, half.y) * 2.0 > MAX_SIDE:
		return
	var center: Vector3 = world.get_center()
	var yaw: float = frame.basis.get_euler().y if upright else 0.0
	var at: Vector3 = Vector3(center.x, world.position.y, center.z)
	at.y = _ground_at(at)
	spots.append(Transform3D(Basis(Vector3.UP, yaw), at))
	halves.append(half)


func _put(multimesh: MultiMesh, index: int, at: Transform3D, half: Vector2, strength: float) -> void:
	var local: Transform3D = global_transform.affine_inverse() * at
	local.origin.y += LIFT
	multimesh.set_instance_transform(index, local)
	multimesh.set_instance_custom_data(index, Color(half.x, half.y, minf(SPREAD, maxf(half.x, half.y)), strength))


func _on_node_added(node: Node) -> void:
	if node is Node3D and get_parent() != null and get_parent().is_ancestor_of(node):
		_follow(node)


func _follow(node: Node) -> void:
	var half: Vector3 = Vector3.ZERO
	var center: Vector3 = Vector3.ZERO
	if node is OverfitCar:
		half = Vector3(CAR.x, 0.0, CAR.y)
	elif node is GarageRobot or node is StreetRobot or node is Skeleton3D:
		half = Vector3(PERSON.x, 0.0, PERSON.y)
	elif node is LooseProp:
		# Le dessin est le premier enfant : ses bornes sont dans le repère de l'objet.
		var box: AABB = LooseProp.visual_bounds(node.get_child(0) as Node3D) if node.get_child_count() > 0 else AABB()
		half = box.size * 0.5
		center = box.get_center()
	if half != Vector3.ZERO and not _movers.has(node as Node3D):
		_movers.append(node as Node3D)
		_sizes.append(half)
		_centers.append(center)


static func _is_moving(item: Node, zone: Node) -> bool:
	var up: Node = item.get_parent()
	while up != null and up != zone:
		if up is Skeleton3D or up is GarageRobot or up is StreetRobot or up is LooseProp or up is OverfitCar or up is VrShadows:
			return true
		up = up.get_parent()
	return false


static func _instance(label: String) -> MultiMeshInstance3D:
	if _material == null:
		var shader: Shader = Shader.new()
		shader.code = SHADER % [FADE_FROM, FADE_TO]
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.render_priority = -10
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = MultiMesh.new()
	instance.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	instance.multimesh.use_custom_data = true
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2.ONE
	instance.multimesh.mesh = quad
	instance.material_override = _material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.custom_aabb = AABB(Vector3(-400, -2, -400), Vector3(800, 6, 800))
	return instance
