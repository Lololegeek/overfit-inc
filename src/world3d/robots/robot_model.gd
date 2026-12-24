class_name RobotModel
extends RefCounted
## Corps 3D d'un robot, assemblé à partir de formes lisses (gélules,
## sphères, anneaux ; léger sur téléphone) selon son allure : aspirateur à roues, drone, chien à pattes, bras
## articulé, humanoïde ou mécha. Peinture brillante de la couleur du corps,
## yeux lumineux. Les pièces qui bougent portent un nom (Rotor, LegL, LegR, Arm).

const DARK: Color = Color(0.12, 0.13, 0.15)
const METAL: Color = Color(0.62, 0.65, 0.7)
const EYES: Color = Color(0.3, 0.95, 1.0)

static var _paints: Dictionary[String, StandardMaterial3D] = {}
## Pièces fixes fusionnées, par allure et couleur (une surface par matière).
static var _merged: Dictionary[String, ArrayMesh] = {}
## Version légère en cours de construction (moins de segments).
static var _light: bool = false
static var _rings: Dictionary[String, TorusMesh] = {}


## `light` : version allégée pour les robots vus de loin (la rue, le téléphone).
static func build(look: StringName, color: Color, light: bool = false) -> Node3D:
	_light = light
	var root: Node3D = Node3D.new()
	root.name = "RobotBody"
	match look:
		&"wheels":
			_vacuum(root, color)
		&"drone":
			_drone(root, color)
		&"legs":
			_dog(root, color)
		&"arm":
			_arm(root, color)
		&"humanoid":
			_humanoid(root, color, 1.0)
		&"mecha":
			_humanoid(root, color, 1.9)
			_mecha_armor(root, color)
		_:
			_vacuum(root, color)
	_merge_static(root, "%s:%s:%s" % [look, color.to_html(), light])
	_light = false
	return root


## Fusionne les pièces qui ne bougent pas en un seul maillage (une surface par
## matière) : un robot coûte quelques appels de dessin au lieu d'une vingtaine.
## Les pièces animées (Rotor, Leg*, Arm*) restent à part.
static func _merge_static(root: Node3D, key: String) -> void:
	var parts: Array[MeshInstance3D] = []
	_collect_static(root, Transform3D.IDENTITY, parts)
	_merge_groups(root, key)
	if parts.size() < 2:
		return
	var mesh: ArrayMesh = _merged.get(key) as ArrayMesh
	if mesh == null:
		var by_material: Dictionary = {}
		for part: MeshInstance3D in parts:
			var material: Material = part.material_override
			if not by_material.has(material):
				by_material[material] = []
			(by_material[material] as Array).append(part)
		mesh = ArrayMesh.new()
		for material: Material in by_material:
			var tool: SurfaceTool = SurfaceTool.new()
			for part: MeshInstance3D in by_material[material]:
				tool.append_from(part.mesh, 0, part.get_meta(&"to_root") as Transform3D)
			tool.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		_merged[key] = mesh
	for part: MeshInstance3D in parts:
		part.get_parent().remove_child(part)
		part.free()
	var merged: MeshInstance3D = MeshInstance3D.new()
	merged.name = "Static"
	merged.mesh = mesh
	root.add_child(merged)
	root.move_child(merged, 0)


## Fusionne aussi l'intérieur de chaque pièce animée (pattes, bras), où qu'elle soit.
static func _merge_groups(node: Node3D, key: String) -> void:
	for child: Node in node.get_children():
		if not child is Node3D or child is MeshInstance3D:
			continue
		var name_text: String = String(child.name)
		if name_text.begins_with("Leg") or name_text.begins_with("Arm"):
			_merge_static(child as Node3D, "%s/%s" % [key, name_text])
		else:
			_merge_groups(child as Node3D, key)


static func _collect_static(node: Node3D, to_root: Transform3D, parts: Array[MeshInstance3D]) -> void:
	for child: Node in node.get_children():
		var child_3d: Node3D = child as Node3D
		if child_3d == null:
			continue
		var name_text: String = String(child.name)
		if name_text.begins_with("Rotor") or name_text.begins_with("Leg") or name_text.begins_with("Arm"):
			continue
		var transform: Transform3D = to_root * child_3d.transform
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null and child.get_child_count() == 0:
			child.set_meta(&"to_root", transform)
			parts.append(child as MeshInstance3D)
		else:
			_collect_static(child_3d, transform, parts)


## Hauteur de la tête (où placer la bulle de parole).
static func height(look: StringName) -> float:
	match look:
		&"wheels":
			return 0.7
		&"drone":
			return 0.6
		&"legs":
			return 1.2
		&"arm":
			return 1.9
		&"humanoid":
			return 2.1
		&"mecha":
			return 3.9
	return 1.0


static func _vacuum(root: Node3D, color: Color) -> void:
	_part(root, &"cylinder", Vector3(0.5, 0.07, 0.5), Vector3(0, 0.075, 0), color)
	_ring(root, 0.235, 0.262, Vector3(0, 0.06, 0), DARK)
	_part(root, &"sphere", Vector3(0.36, 0.08, 0.36), Vector3(0, 0.11, 0), color.lightened(0.12))
	_part(root, &"cylinder", Vector3(0.12, 0.03, 0.12), Vector3(0, 0.15, -0.06), METAL)
	_part(root, &"cylinder", Vector3(0.05, 0.012, 0.05), Vector3(0, 0.168, -0.06), EYES, 2.0)
	var bumper: MeshInstance3D = _part(root, &"capsule", Vector3(0.05, 0.3, 0.05), Vector3(0, 0.07, 0.235), DARK)
	bumper.rotation.z = PI * 0.5
	_part(root, &"box", Vector3(0.16, 0.018, 0.01), Vector3(0, 0.095, 0.252), EYES, 2.5)
	for side: float in [-1.0, 1.0]:
		_part(root, &"cylinder", Vector3(0.1, 0.006, 0.1), Vector3(side * 0.17, 0.012, 0.17), DARK)


static func _drone(root: Node3D, color: Color) -> void:
	_part(root, &"sphere", Vector3(0.3, 0.12, 0.36), Vector3.ZERO, color)
	_part(root, &"sphere", Vector3(0.2, 0.06, 0.22), Vector3(0, 0.05, -0.02), color.lightened(0.15))
	_part(root, &"sphere", Vector3(0.11, 0.11, 0.11), Vector3(0, -0.07, 0.12), DARK)
	_part(root, &"sphere", Vector3(0.05, 0.05, 0.03), Vector3(0, -0.07, 0.17), EYES, 2.0)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var tip: Vector3 = Vector3(corner.x * 0.3, 0.03, corner.y * 0.3)
		var arm: MeshInstance3D = _part(root, &"capsule", Vector3(0.045, 0.4, 0.045), tip * 0.5, DARK)
		arm.rotation = Vector3(PI * 0.5, atan2(corner.x, corner.y), 0)
		_part(root, &"cylinder", Vector3(0.07, 0.06, 0.07), tip, color.darkened(0.2))
		_ring(root, 0.17, 0.185, tip + Vector3(0, 0.05, 0), METAL)
		var rotor: MeshInstance3D = _part(root, &"box", Vector3(0.32, 0.008, 0.035), tip + Vector3(0, 0.065, 0), METAL)
		rotor.name = "Rotor"
	for side: float in [-1.0, 1.0]:
		var skid: MeshInstance3D = _part(root, &"capsule", Vector3(0.025, 0.3, 0.025), Vector3(side * 0.08, -0.14, 0), METAL)
		skid.rotation.x = PI * 0.5
		_part(root, &"capsule", Vector3(0.02, 0.12, 0.02), Vector3(side * 0.08, -0.09, 0), METAL)


static func _dog(root: Node3D, color: Color) -> void:
	var torso: MeshInstance3D = _part(root, &"capsule", Vector3(0.3, 0.72, 0.3), Vector3(0, 0.56, -0.02), color)
	torso.rotation.x = PI * 0.5
	torso.scale = Vector3(1.1, 1.0, 0.85)
	_part(root, &"sphere", Vector3(0.26, 0.1, 0.46), Vector3(0, 0.69, -0.03), DARK)
	var neck: MeshInstance3D = _part(root, &"capsule", Vector3(0.12, 0.22, 0.12), Vector3(0, 0.68, 0.33), DARK)
	neck.rotation.x = -0.7
	_part(root, &"sphere", Vector3(0.24, 0.2, 0.3), Vector3(0, 0.78, 0.45), color)
	_part(root, &"sphere", Vector3(0.2, 0.13, 0.12), Vector3(0, 0.77, 0.56), DARK)
	_part(root, &"box", Vector3(0.14, 0.03, 0.01), Vector3(0, 0.79, 0.618), EYES, 2.5)
	for side: float in [-1.0, 1.0]:
		var ear: MeshInstance3D = _part(root, &"cone", Vector3(0.07, 0.12, 0.07), Vector3(side * 0.08, 0.9, 0.4), color.darkened(0.15))
		ear.rotation.z = -side * 0.25
	var tail: MeshInstance3D = _part(root, &"capsule", Vector3(0.04, 0.28, 0.04), Vector3(0, 0.72, -0.42), DARK)
	tail.rotation.x = -0.6
	for index: int in 4:
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var front: float = 0.24 if index < 2 else -0.26
		var hip: Node3D = Node3D.new()
		hip.name = "LegL" if (index == 0 or index == 3) else "LegR"
		hip.position = Vector3(side * 0.15, 0.52, front)
		root.add_child(hip, true)
		_part(hip, &"sphere", Vector3(0.11, 0.11, 0.11), Vector3.ZERO, color.darkened(0.2))
		var thigh: MeshInstance3D = _part(hip, &"capsule", Vector3(0.075, 0.26, 0.075), Vector3(0, -0.11, 0.03), DARK)
		thigh.rotation.x = -0.25
		_part(hip, &"sphere", Vector3(0.07, 0.07, 0.07), Vector3(0, -0.23, 0.06), METAL)
		var shin: MeshInstance3D = _part(hip, &"capsule", Vector3(0.06, 0.26, 0.06), Vector3(0, -0.36, 0.03), DARK)
		shin.rotation.x = 0.25
		_part(hip, &"sphere", Vector3(0.09, 0.05, 0.11), Vector3(0, -0.495, 0.02), METAL)


static func _arm(root: Node3D, color: Color) -> void:
	_part(root, &"cylinder", Vector3(0.66, 0.14, 0.66), Vector3(0, 0.07, 0), DARK)
	_ring(root, 0.3, 0.34, Vector3(0, 0.15, 0), METAL)
	_part(root, &"cylinder", Vector3(0.46, 0.16, 0.46), Vector3(0, 0.22, 0), color.darkened(0.15))
	_part(root, &"cylinder", Vector3(0.36, 0.18, 0.36), Vector3(0, 0.38, 0), color)
	var arm: Node3D = Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(0, 0.5, 0)
	root.add_child(arm)
	var shoulder: MeshInstance3D = _part(arm, &"cylinder", Vector3(0.24, 0.3, 0.24), Vector3(0, 0.04, 0), METAL)
	shoulder.rotation.z = PI * 0.5
	_part(arm, &"capsule", Vector3(0.15, 0.86, 0.15), Vector3(0, 0.42, 0), color)
	var elbow: MeshInstance3D = _part(arm, &"cylinder", Vector3(0.2, 0.24, 0.2), Vector3(0, 0.84, 0), METAL)
	elbow.rotation.z = PI * 0.5
	var fore: MeshInstance3D = _part(arm, &"capsule", Vector3(0.12, 0.74, 0.12), Vector3(0, 1.05, 0.3), color)
	fore.rotation.x = deg_to_rad(60)
	_part(arm, &"sphere", Vector3(0.14, 0.14, 0.14), Vector3(0, 1.23, 0.6), METAL)
	_part(arm, &"cylinder", Vector3(0.16, 0.06, 0.16), Vector3(0, 1.2, 0.66), DARK).rotation.x = deg_to_rad(60)
	for side: float in [-1.0, 1.0]:
		var finger: MeshInstance3D = _part(arm, &"capsule", Vector3(0.035, 0.16, 0.035), Vector3(side * 0.05, 1.16, 0.74), DARK)
		finger.rotation = Vector3(deg_to_rad(60), 0, side * 0.25)
	_part(arm, &"sphere", Vector3(0.04, 0.04, 0.02), Vector3(0, 1.27, 0.66), EYES, 2.5)


static func _humanoid(root: Node3D, color: Color, size: float) -> void:
	var body: Node3D = Node3D.new()
	body.name = "Frame"
	body.scale = Vector3.ONE * size
	root.add_child(body)
	_part(body, &"sphere", Vector3(0.46, 0.56, 0.3), Vector3(0, 1.24, 0), color)
	_part(body, &"sphere", Vector3(0.3, 0.26, 0.08), Vector3(0, 1.3, 0.13), color.lightened(0.18))
	_part(body, &"sphere", Vector3(0.07, 0.07, 0.03), Vector3(0, 1.3, 0.17), EYES, 2.0)
	_part(body, &"capsule", Vector3(0.26, 0.3, 0.22), Vector3(0, 0.98, 0), DARK)
	_part(body, &"sphere", Vector3(0.34, 0.2, 0.24), Vector3(0, 0.88, 0), color.darkened(0.15))
	_part(body, &"cylinder", Vector3(0.09, 0.1, 0.09), Vector3(0, 1.53, 0), DARK)
	_part(body, &"sphere", Vector3(0.27, 0.3, 0.28), Vector3(0, 1.71, 0), color)
	_part(body, &"sphere", Vector3(0.23, 0.15, 0.1), Vector3(0, 1.72, 0.1), DARK)
	_part(body, &"box", Vector3(0.13, 0.028, 0.01), Vector3(0, 1.725, 0.146), EYES, 2.5)
	for side: float in [-1.0, 1.0]:
		_part(body, &"cylinder", Vector3(0.06, 0.04, 0.06), Vector3(side * 0.14, 1.72, 0), METAL).rotation.z = PI * 0.5
		var shoulder: Node3D = Node3D.new()
		shoulder.name = "ArmL" if side < 0.0 else "ArmR"
		shoulder.position = Vector3(side * 0.29, 1.42, 0)
		body.add_child(shoulder)
		_part(shoulder, &"sphere", Vector3(0.15, 0.15, 0.15), Vector3.ZERO, color.darkened(0.1))
		_part(shoulder, &"capsule", Vector3(0.085, 0.3, 0.085), Vector3(0, -0.17, 0), DARK)
		_part(shoulder, &"sphere", Vector3(0.08, 0.08, 0.08), Vector3(0, -0.33, 0), METAL)
		_part(shoulder, &"capsule", Vector3(0.09, 0.28, 0.09), Vector3(0, -0.48, 0.02), color)
		_part(shoulder, &"sphere", Vector3(0.08, 0.1, 0.06), Vector3(0, -0.66, 0.02), DARK)
		var hip: Node3D = Node3D.new()
		hip.name = "LegL" if side < 0.0 else "LegR"
		hip.position = Vector3(side * 0.11, 0.84, 0)
		body.add_child(hip)
		_part(hip, &"capsule", Vector3(0.12, 0.4, 0.12), Vector3(0, -0.18, 0), DARK)
		_part(hip, &"sphere", Vector3(0.1, 0.1, 0.1), Vector3(0, -0.4, 0.01), METAL)
		_part(hip, &"capsule", Vector3(0.11, 0.38, 0.11), Vector3(0, -0.6, 0), color)
		_part(hip, &"sphere", Vector3(0.12, 0.07, 0.24), Vector3(0, -0.81, 0.04), color.darkened(0.25))


static func _mecha_armor(root: Node3D, color: Color) -> void:
	var body: Node3D = root.get_node("Frame") as Node3D
	for side: float in [-1.0, 1.0]:
		_part(body, &"sphere", Vector3(0.24, 0.16, 0.28), Vector3(side * 0.34, 1.53, 0), color.darkened(0.25))
		_part(body, &"box", Vector3(0.05, 0.12, 0.2), Vector3(side * 0.47, 1.5, 0), DARK)
	_part(body, &"capsule", Vector3(0.14, 0.3, 0.1), Vector3(-0.08, 1.24, -0.18), DARK)
	_part(body, &"capsule", Vector3(0.14, 0.3, 0.1), Vector3(0.08, 1.24, -0.18), DARK)
	_part(body, &"cylinder", Vector3(0.02, 0.3, 0.02), Vector3(0.1, 1.95, 0), METAL)
	_part(body, &"sphere", Vector3(0.04, 0.04, 0.04), Vector3(0.1, 2.1, 0), Color(1.0, 0.35, 0.3), 2.0)


static func _part(parent: Node3D, shape: StringName, size: Vector3, at: Vector3, color: Color,
		glow: float = 0.0) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = MeshCache.smooth(shape, size, _light)
	if (shape == &"sphere" or shape == &"capsule") and not is_equal_approx(size.z, size.x):
		instance.scale.z = size.z / size.x
	instance.position = at
	instance.material_override = MeshCache.material(color, glow) if glow > 0.0 or color == DARK else paint(color)
	parent.add_child(instance)
	return instance


## Anneau plat (pare-chocs, garde d'hélice), couché à l'horizontale.
static func _ring(parent: Node3D, inner: float, outer: float, at: Vector3, color: Color) -> MeshInstance3D:
	var key: String = "ring:%.3f:%.3f:%s" % [inner, outer, _light]
	if not _rings.has(key):
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = inner
		torus.outer_radius = outer
		torus.rings = 14 if _light else 32
		torus.ring_segments = 5 if _light else 8
		_rings[key] = torus
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = _rings[key]
	instance.position = at
	instance.material_override = MeshCache.material(color) if color == DARK else paint(color)
	parent.add_child(instance)
	return instance


## Peinture brillante de carrosserie, partagée par couleur.
static func paint(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _paints.has(key):
		return _paints[key]
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.metallic = 0.35
	paint.roughness = 0.32
	_paints[key] = paint
	return paint
