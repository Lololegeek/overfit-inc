class_name RobotModel
extends RefCounted
## Corps 3D d'un robot, assemblé à partir de formes simples (léger sur
## téléphone) selon son allure : aspirateur à roues, drone, chien à pattes, bras
## articulé, humanoïde ou mécha. Peinture brillante de la couleur du corps,
## yeux lumineux. Les pièces qui bougent portent un nom (Rotor, LegL, LegR, Arm).

const DARK: Color = Color(0.12, 0.13, 0.15)
const METAL: Color = Color(0.62, 0.65, 0.7)
const EYES: Color = Color(0.3, 0.95, 1.0)

static var _paints: Dictionary[String, StandardMaterial3D] = {}


static func build(look: StringName, color: Color) -> Node3D:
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
	return root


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
	_part(root, &"cylinder", Vector3(0.52, 0.1, 0.52), Vector3(0, 0.08, 0), color)
	_part(root, &"cylinder", Vector3(0.54, 0.05, 0.54), Vector3(0, 0.05, 0), DARK)
	_part(root, &"sphere", Vector3(0.16, 0.16, 0.16), Vector3(0, 0.15, 0.08), METAL)
	_part(root, &"box", Vector3(0.24, 0.03, 0.04), Vector3(0, 0.12, 0.25), EYES, 2.5)


static func _drone(root: Node3D, color: Color) -> void:
	_part(root, &"box", Vector3(0.34, 0.1, 0.34), Vector3.ZERO, color)
	_part(root, &"sphere", Vector3(0.16, 0.16, 0.16), Vector3(0, -0.07, 0.12), DARK)
	_part(root, &"box", Vector3(0.12, 0.03, 0.02), Vector3(0, 0.0, 0.18), EYES, 2.5)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var tip: Vector3 = Vector3(corner.x * 0.32, 0.04, corner.y * 0.32)
		var arm: MeshInstance3D = _part(root, &"box", Vector3(0.05, 0.03, 0.42), tip * 0.5, DARK)
		arm.rotation.y = atan2(corner.x, corner.y)
		_part(root, &"cylinder", Vector3(0.05, 0.06, 0.05), tip, DARK)
		var rotor: MeshInstance3D = _part(root, &"box", Vector3(0.34, 0.01, 0.04), tip + Vector3(0, 0.05, 0), METAL)
		rotor.name = "Rotor"
	_part(root, &"box", Vector3(0.03, 0.14, 0.03), Vector3(0.06, -0.12, 0), METAL)
	_part(root, &"box", Vector3(0.03, 0.14, 0.03), Vector3(-0.06, -0.12, 0), METAL)


static func _dog(root: Node3D, color: Color) -> void:
	_part(root, &"box", Vector3(0.32, 0.24, 0.7), Vector3(0, 0.55, 0), color)
	_part(root, &"box", Vector3(0.26, 0.2, 0.28), Vector3(0, 0.68, 0.45), color)
	_part(root, &"box", Vector3(0.22, 0.06, 0.02), Vector3(0, 0.7, 0.6), EYES, 2.5)
	_part(root, &"box", Vector3(0.3, 0.06, 0.5), Vector3(0, 0.69, -0.02), DARK)
	_part(root, &"cylinder", Vector3(0.02, 0.3, 0.02), Vector3(0, 0.75, -0.42), DARK)
	for index: int in 4:
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var front: float = 0.25 if index < 2 else -0.25
		var hip: Node3D = Node3D.new()
		hip.name = "LegL" if (index == 0 or index == 3) else "LegR"
		hip.position = Vector3(side * 0.17, 0.48, front)
		root.add_child(hip, true)
		_part(hip, &"box", Vector3(0.07, 0.42, 0.07), Vector3(0, -0.21, 0), DARK)
		_part(hip, &"sphere", Vector3(0.09, 0.09, 0.09), Vector3(0, -0.44, 0), METAL)


static func _arm(root: Node3D, color: Color) -> void:
	_part(root, &"box", Vector3(0.7, 0.22, 0.7), Vector3(0, 0.18, 0), DARK)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_part(root, &"sphere", Vector3(0.14, 0.14, 0.14), Vector3(corner.x * 0.3, 0.07, corner.y * 0.3), METAL)
	_part(root, &"cylinder", Vector3(0.4, 0.2, 0.4), Vector3(0, 0.38, 0), color)
	var arm: Node3D = Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(0, 0.5, 0)
	root.add_child(arm)
	_part(arm, &"cylinder", Vector3(0.14, 0.8, 0.14), Vector3(0, 0.4, 0), color)
	_part(arm, &"sphere", Vector3(0.2, 0.2, 0.2), Vector3(0, 0.82, 0), METAL)
	var fore: MeshInstance3D = _part(arm, &"cylinder", Vector3(0.11, 0.7, 0.11), Vector3(0, 1.05, 0.3), color)
	fore.rotation.x = deg_to_rad(60)
	_part(arm, &"box", Vector3(0.18, 0.08, 0.12), Vector3(0, 1.2, 0.62), DARK)
	_part(arm, &"box", Vector3(0.12, 0.03, 0.02), Vector3(0, 1.22, 0.69), EYES, 2.5)


static func _humanoid(root: Node3D, color: Color, size: float) -> void:
	var body: Node3D = Node3D.new()
	body.name = "Frame"
	body.scale = Vector3.ONE * size
	root.add_child(body)
	_part(body, &"box", Vector3(0.44, 0.52, 0.26), Vector3(0, 1.22, 0), color)
	_part(body, &"box", Vector3(0.36, 0.18, 0.22), Vector3(0, 0.9, 0), DARK)
	_part(body, &"sphere", Vector3(0.1, 0.1, 0.1), Vector3(0, 1.3, 0.13), EYES, 2.0)
	_part(body, &"cylinder", Vector3(0.1, 0.1, 0.1), Vector3(0, 1.52, 0), DARK)
	_part(body, &"sphere", Vector3(0.3, 0.3, 0.3), Vector3(0, 1.7, 0), color)
	_part(body, &"box", Vector3(0.24, 0.06, 0.06), Vector3(0, 1.71, 0.13), EYES, 2.5)
	for side: float in [-1.0, 1.0]:
		var shoulder: Node3D = Node3D.new()
		shoulder.name = "ArmL" if side < 0.0 else "ArmR"
		shoulder.position = Vector3(side * 0.29, 1.42, 0)
		body.add_child(shoulder)
		_part(shoulder, &"sphere", Vector3(0.13, 0.13, 0.13), Vector3.ZERO, METAL)
		_part(shoulder, &"cylinder", Vector3(0.09, 0.62, 0.09), Vector3(0, -0.33, 0), DARK)
		_part(shoulder, &"sphere", Vector3(0.11, 0.11, 0.11), Vector3(0, -0.66, 0), color)
		var hip: Node3D = Node3D.new()
		hip.name = "LegL" if side < 0.0 else "LegR"
		hip.position = Vector3(side * 0.12, 0.84, 0)
		body.add_child(hip)
		_part(hip, &"cylinder", Vector3(0.12, 0.78, 0.12), Vector3(0, -0.4, 0), DARK)
		_part(hip, &"box", Vector3(0.14, 0.07, 0.24), Vector3(0, -0.8, 0.04), color)


static func _mecha_armor(root: Node3D, color: Color) -> void:
	var body: Node3D = root.get_node("Frame") as Node3D
	for side: float in [-1.0, 1.0]:
		_part(body, &"box", Vector3(0.22, 0.14, 0.26), Vector3(side * 0.34, 1.52, 0), color.darkened(0.25))
	_part(body, &"box", Vector3(0.3, 0.2, 0.1), Vector3(0, 1.2, -0.17), DARK)
	_part(body, &"cylinder", Vector3(0.02, 0.3, 0.02), Vector3(0.1, 1.95, 0), METAL)


static func _part(parent: Node3D, shape: StringName, size: Vector3, at: Vector3, color: Color,
		glow: float = 0.0) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = MeshCache.mesh(shape, size)
	instance.position = at
	instance.material_override = MeshCache.material(color, glow) if glow > 0.0 or color == DARK else _paint(color)
	parent.add_child(instance)
	return instance


## Peinture brillante de carrosserie, partagée par couleur.
static func _paint(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _paints.has(key):
		return _paints[key]
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.metallic = 0.35
	paint.roughness = 0.32
	_paints[key] = paint
	return paint
