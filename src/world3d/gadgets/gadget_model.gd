class_name GadgetModel
extends RefCounted
## Prototype 3D d'un gadget IA, assemblé à partir de formes simples (léger sur
## téléphone) selon sa forme : breloque porte-clés à écran, broche, galet de
## salon, veilleuse e-ink, peluche, lunettes ou bague. Les options se voient :
## écran aux yeux lumineux, objectif de caméra, antenne, oreilles en silicone.
## Face avant vers +Z, posé sur Y = 0, à peu près à l'échelle réelle.

const DARK: Color = Color(0.08, 0.09, 0.11)
const METAL: Color = Color(0.72, 0.74, 0.78)
const EYES: Color = Color(0.45, 0.95, 1.0)
const PAPER: Color = Color(0.86, 0.85, 0.8)

static var _toruses: Dictionary[String, TorusMesh] = {}


static func build(look: StringName, color: Color, options: Array[StringName]) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Gadget"
	match look:
		&"charm":
			_charm(root, color, options)
		&"pin":
			_pin(root, color, options)
		&"speaker":
			_speaker(root, color, options)
		&"frame":
			_frame(root, color, options)
		&"plush":
			_plush(root, color, options)
		&"glasses":
			_glasses(root, color, options)
		&"ring":
			_ring(root, color, options)
		_:
			_charm(root, color, options)
	return root


## Hauteur approximative, pour poser une étiquette au-dessus.
static func height(look: StringName) -> float:
	match look:
		&"charm":
			return 0.13
		&"plush":
			return 0.2
		&"frame":
			return 0.15
		&"speaker":
			return 0.09
	return 0.07


static func _charm(root: Node3D, color: Color, options: Array[StringName]) -> void:
	var body: MeshInstance3D = _part(root, &"cylinder", Vector3(0.085, 0.03, 0.085), Vector3(0, 0.045, 0), color)
	body.rotation.x = PI * 0.5
	var screen: MeshInstance3D = _part(root, &"cylinder", Vector3(0.062, 0.004, 0.062), Vector3(0, 0.045, 0.016), DARK)
	screen.rotation.x = PI * 0.5
	_face(root, Vector3(0, 0.047, 0.019), 0.016, options)
	var hoop: MeshInstance3D = _torus(root, 0.012, 0.016, Vector3(0, 0.1, 0), METAL)
	hoop.rotation.z = PI * 0.5
	_torus(root, 0.016, 0.02, Vector3(0, 0.125, 0), METAL).rotation.x = PI * 0.5
	_options(root, color, options, Vector3(0, 0.088, 0), 0.032)


static func _pin(root: Node3D, color: Color, options: Array[StringName]) -> void:
	_part(root, &"box", Vector3(0.06, 0.07, 0.018), Vector3(0, 0.035, 0), color)
	_part(root, &"box", Vector3(0.05, 0.035, 0.004), Vector3(0, 0.042, 0.01), DARK)
	_face(root, Vector3(0, 0.043, 0.0125), 0.011, options)
	_part(root, &"box", Vector3(0.012, 0.05, 0.008), Vector3(0, 0.04, -0.013), METAL)
	_part(root, &"sphere", Vector3(0.014, 0.014, 0.01), Vector3(0, 0.014, 0.01), DARK)
	_options(root, color, options, Vector3(0, 0.07, 0), 0.026)


static func _speaker(root: Node3D, color: Color, options: Array[StringName]) -> void:
	_part(root, &"cylinder", Vector3(0.13, 0.06, 0.13), Vector3(0, 0.03, 0), color)
	_part(root, &"sphere", Vector3(0.13, 0.04, 0.13), Vector3(0, 0.06, 0), color)
	_torus(root, 0.058, 0.066, Vector3(0, 0.012, 0), EYES, 2.5)
	_part(root, &"box", Vector3(0.05, 0.016, 0.004), Vector3(0, 0.045, 0.065), DARK)
	_face(root, Vector3(0, 0.045, 0.068), 0.01, options)
	_options(root, color, options, Vector3(0, 0.08, 0), 0.04)


static func _frame(root: Node3D, color: Color, options: Array[StringName]) -> void:
	var stand: Node3D = Node3D.new()
	stand.rotation.x = -0.18
	root.add_child(stand)
	_part(stand, &"box", Vector3(0.14, 0.11, 0.014), Vector3(0, 0.065, 0), color)
	_part(stand, &"box", Vector3(0.12, 0.09, 0.004), Vector3(0, 0.065, 0.008), PAPER)
	_part(stand, &"box", Vector3(0.07, 0.006, 0.001), Vector3(0, 0.085, 0.0105), DARK)
	_part(stand, &"box", Vector3(0.09, 0.004, 0.001), Vector3(0, 0.068, 0.0105), DARK)
	_part(stand, &"box", Vector3(0.05, 0.004, 0.001), Vector3(0, 0.055, 0.0105), DARK)
	_part(root, &"box", Vector3(0.02, 0.09, 0.008), Vector3(0, 0.04, -0.03), color).rotation.x = 0.5
	_options(root, color, options, Vector3(0, 0.125, -0.012), 0.05)


static func _plush(root: Node3D, color: Color, options: Array[StringName]) -> void:
	_part(root, &"sphere", Vector3(0.11, 0.1, 0.09), Vector3(0, 0.05, 0), color)
	_part(root, &"sphere", Vector3(0.1, 0.09, 0.09), Vector3(0, 0.13, 0.005), color)
	for side: float in [-1.0, 1.0]:
		_part(root, &"sphere", Vector3(0.035, 0.035, 0.02), Vector3(side * 0.038, 0.175, 0), color)
		_part(root, &"sphere", Vector3(0.035, 0.03, 0.03), Vector3(side * 0.045, 0.02, 0.03), color)
	_part(root, &"sphere", Vector3(0.04, 0.026, 0.02), Vector3(0, 0.115, 0.045), color.lightened(0.35))
	_part(root, &"sphere", Vector3(0.012, 0.009, 0.008), Vector3(0, 0.122, 0.055), DARK)
	for side: float in [-1.0, 1.0]:
		_part(root, &"sphere", Vector3(0.012, 0.012, 0.006), Vector3(side * 0.022, 0.14, 0.046),
				EYES if options.has(&"oled") else DARK, 2.5 if options.has(&"oled") else 0.0)
	_options(root, color, options.filter(func(id: StringName) -> bool: return id != &"oled" and id != &"doudou"),
			Vector3(0, 0.19, 0), 0.04)


static func _glasses(root: Node3D, color: Color, options: Array[StringName]) -> void:
	for side: float in [-1.0, 1.0]:
		var rim: MeshInstance3D = _torus(root, 0.021, 0.026, Vector3(side * 0.033, 0.035, 0.03), color)
		rim.rotation.x = PI * 0.5
		var lens: MeshInstance3D = _part(root, &"cylinder", Vector3(0.044, 0.002, 0.044), Vector3(side * 0.033, 0.035, 0.03),
				Color(0.2, 0.35, 0.45))
		lens.rotation.x = PI * 0.5
		_part(root, &"box", Vector3(0.005, 0.006, 0.12), Vector3(side * 0.06, 0.038, -0.03), color)
	_part(root, &"box", Vector3(0.016, 0.005, 0.005), Vector3(0, 0.042, 0.03), color)
	if options.has(&"oled"):
		_part(root, &"box", Vector3(0.016, 0.01, 0.001), Vector3(0.033, 0.042, 0.032), EYES, 2.0)
	if options.has(&"camera"):
		_part(root, &"sphere", Vector3(0.008, 0.008, 0.006), Vector3(-0.058, 0.043, 0.03), DARK)
	if options.has(&"reseau"):
		_part(root, &"box", Vector3(0.002, 0.02, 0.002), Vector3(0.06, 0.05, -0.05), METAL)


static func _ring(root: Node3D, color: Color, options: Array[StringName]) -> void:
	var band: MeshInstance3D = _torus(root, 0.017, 0.022, Vector3(0, 0.022, 0), color)
	band.rotation.x = PI * 0.5
	_part(root, &"box", Vector3(0.012, 0.006, 0.01), Vector3(0, 0.044, 0), DARK)
	_part(root, &"box", Vector3(0.008, 0.002, 0.006), Vector3(0, 0.0475, 0), EYES, 2.5)
	if options.has(&"camera"):
		_part(root, &"sphere", Vector3(0.005, 0.005, 0.004), Vector3(0, 0.044, 0.006), DARK)


## Petit visage lumineux (écran OLED) ou point LED sans écran.
static func _face(root: Node3D, center: Vector3, spread: float, options: Array[StringName]) -> void:
	if options.has(&"oled"):
		for side: float in [-1.0, 1.0]:
			_part(root, &"box", Vector3(spread * 0.45, spread * 0.85, 0.002), center + Vector3(side * spread * 0.6, spread * 0.25, 0),
					EYES, 2.5)
		_part(root, &"box", Vector3(spread * 0.9, spread * 0.18, 0.002), center + Vector3(0, -spread * 0.55, 0), EYES, 2.0)
	else:
		_part(root, &"sphere", Vector3(spread * 0.4, spread * 0.4, 0.002), center, EYES, 2.0)


## Caméra, antenne 5G et oreilles en silicone, posées autour du `top`.
static func _options(root: Node3D, color: Color, options: Array[StringName], top: Vector3, width: float) -> void:
	if options.has(&"camera"):
		_part(root, &"sphere", Vector3(0.012, 0.012, 0.008), top + Vector3(0, -0.012, width * 0.45), DARK)
	if options.has(&"reseau"):
		_part(root, &"box", Vector3(0.003, 0.035, 0.003), top + Vector3(width * 0.55, 0.012, 0), METAL)
		_part(root, &"sphere", Vector3(0.008, 0.008, 0.008), top + Vector3(width * 0.55, 0.03, 0), Color(1.0, 0.35, 0.3), 2.0)
	if options.has(&"doudou"):
		for side: float in [-1.0, 1.0]:
			var ear: MeshInstance3D = _part(root, &"sphere", Vector3(0.026, 0.03, 0.012), top + Vector3(side * width * 0.75, 0.0, 0),
					color.lightened(0.2))
			ear.rotation.z = -side * 0.4


static func _part(parent: Node3D, shape: StringName, size: Vector3, at: Vector3, color: Color,
		glow: float = 0.0) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = MeshCache.smooth(shape, size)
	if shape == &"sphere" and not is_equal_approx(size.z, size.x):
		instance.scale.z = size.z / size.x
	instance.position = at
	instance.material_override = MeshCache.material(color, glow) if glow > 0.0 or color == DARK else _gloss(color)
	parent.add_child(instance)
	return instance


static func _torus(parent: Node3D, inner: float, outer: float, at: Vector3, color: Color, glow: float = 0.0) -> MeshInstance3D:
	var key: String = "%.3f:%.3f" % [inner, outer]
	if not _toruses.has(key):
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = inner
		torus.outer_radius = outer
		torus.rings = 40
		torus.ring_segments = 12
		_toruses[key] = torus
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = _toruses[key]
	instance.position = at
	instance.material_override = MeshCache.material(color, glow) if glow > 0.0 else _gloss(color)
	parent.add_child(instance)
	return instance


## Plastique brillant de la couleur du gadget, partagé avec les robots.
static func _gloss(color: Color) -> StandardMaterial3D:
	return MeshCache.material(color, 0.0) if color == METAL else RobotModel.paint(color)
