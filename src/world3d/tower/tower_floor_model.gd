class_name TowerFloorModel
extends RefCounted
## Un étage du Gratte-Cloud, en 3D : la même dalle et la même enseigne pour
## tous, puis une façade selon l'allure de l'aménagement (`TowerOptionDef.look`).
## Repère : centre de l'étage au sol, façade principale vers +z.

const HEIGHT: float = 5.4
const BASE_WIDTH: float = 14.0
const TAPER: float = 0.045
const SLAB: float = 0.35
const FASCIA: float = 1.15
const CONCRETE: Color = Color(0.78, 0.77, 0.74)
const STEEL: Color = Color(0.32, 0.34, 0.38)
const DARK: Color = Color(0.1, 0.11, 0.14)
const CREAM: Color = Color(0.93, 0.9, 0.82)


static func width(index: int) -> float:
	return BASE_WIDTH * (1.0 - TAPER * index)


## Étage fini. `props` sert aux plantes et au reste du décor (null : sans).
static func build(option: TowerOptionDef, index: int, props: PropCatalog = null) -> Node3D:
	var kit: TowerKit = TowerKit.create("Floor%d" % index)
	var half: float = width(index) * 0.5
	_slab(kit, half)
	_fascia(kit, option, half)
	match option.look:
		&"shop":
			_shop(kit, option.color, half)
		&"gallery":
			_gallery(kit, option.color, half)
		&"robots":
			_robots(kit, option.color, half)
		&"jungle":
			_jungle(kit, option.color, half, props)
		&"screens":
			_screens(kit, option.color, half)
		&"stone":
			_stone(kit, option.color, half)
		&"servers":
			_servers(kit, option.color, half)
		&"arcade":
			_arcade(kit, option.color, half)
		&"capsules":
			_capsules(kit, option.color, half)
		&"antenna":
			_curtain(kit, option.color, half, 6)
			TowerCrown.dish(kit, option.color, half)
		&"dome":
			_curtain(kit, option.color, half, 6)
			TowerCrown.telescope(kit, option.color, half)
		&"helipad", &"pigeon", &"rocket":
			_curtain(kit, option.color, half, 5)
			TowerCrown.summit(kit, option, half, HEIGHT, props)
		_:
			_curtain(kit, option.color, half, 8)
	return kit.finish()


static func _slab(kit: TowerKit, half: float) -> void:
	kit.wall(&"concrete", Vector3(0, SLAB * 0.5, 0), Vector3(half * 2.0 + 0.7, SLAB, half * 2.0 + 0.7), CONCRETE)


## Bandeau du haut avec l'enseigne, sur les quatre côtés.
static func _fascia(kit: TowerKit, option: TowerOptionDef, half: float) -> void:
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		kit.solid(Vector3(0, HEIGHT - FASCIA * 0.5, -0.02), Vector3(half * 2.0 + 0.3, FASCIA, 0.34), DARK, frame)
		kit.neon(Vector3(0, HEIGHT - FASCIA - 0.03, 0.17), Vector3(half * 2.0 + 0.32, 0.07, 0.05), option.color, frame)
		# Personne ne passe derrière la tour : pas d'enseigne de ce côté.
		if face != 2:
			kit.text(option.sign_text, Vector3(0, HEIGHT - FASCIA * 0.5, 0.17), 1.05, option.color.lightened(0.3), half * 2.0 - 0.8, frame)


static func _wall_height() -> float:
	return HEIGHT - FASCIA - SLAB


## Corps plein sur toute la hauteur de façade, en retrait de `inset`.
static func _core(kit: TowerKit, kind: StringName, tint: Color, half: float, inset: float) -> void:
	var tall: float = HEIGHT - SLAB
	kit.wall(kind, Vector3(0, SLAB + tall * 0.5, 0), Vector3((half - inset) * 2.0, tall, (half - inset) * 2.0), tint)


## Rangée de `count` vitres par façade, séparées par des montants.
static func _bays(kit: TowerKit, color: Color, half: float, count: int, glass: Vector2, bottom: float, out: float,
		mullion: Color, mullion_width: float) -> void:
	var step: float = half * 2.0 / count
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for bay: int in count:
			var x: float = (float(bay) - float(count - 1) * 0.5) * step
			kit.pane(Vector3(x, bottom + glass.y * 0.5, out), Vector3(glass.x * step, glass.y, 0.06), color, frame)
		for post: int in count + 1:
			var x: float = (float(post) - float(count) * 0.5) * step
			kit.solid(Vector3(clampf(x, -half + mullion_width * 0.5, half - mullion_width * 0.5), SLAB + _wall_height() * 0.5, out),
					Vector3(mullion_width, _wall_height(), 0.24), mullion, frame)


## Mur-rideau : tout en verre, montants fins, une ligne d'allège.
static func _curtain(kit: TowerKit, color: Color, half: float, count: int) -> void:
	_core(kit, &"facade_tiles", Color(0.3, 0.33, 0.38), half, 0.25)
	_bays(kit, color.lerp(Color.WHITE, 0.35), half, count, Vector2(0.94, _wall_height() - 0.15), SLAB + 0.05, -0.1, STEEL, 0.12)
	for face: int in 4:
		kit.solid(Vector3(0, SLAB + 1.0, -0.02), Vector3(half * 2.0, 0.08, 0.2), STEEL, TowerKit.side(face, half))


static func _shop(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"painted_brick", color.lerp(CREAM, 0.55), half, 0.25)
	_bays(kit, Color(1.0, 0.82, 0.5), half, 3, Vector2(0.78, 2.9), SLAB + 0.5, -0.12, color.darkened(0.35), 0.35)
	# Auvent rayé au-dessus des vitrines.
	var stripes: int = 14
	var step: float = half * 2.0 / stripes
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), Vector3(0, HEIGHT - FASCIA - 0.45, 0.6))
		for stripe: int in stripes:
			kit.solid(Vector3((float(stripe) - float(stripes - 1) * 0.5) * step, 0, 0), Vector3(step, 0.08, 1.5),
					color if stripe % 2 == 0 else Color(0.97, 0.95, 0.9), frame)
	# Les broches tournent derrière la vitre (en vrai : devant, pour l'odeur).
	for spit: int in 3:
		var at: Vector3 = Vector3((spit - 1) * half * 0.667, 0, half + 0.35)
		kit.shape(&"cylinder", at + Vector3(0, SLAB + 1.45, 0), Vector3(0.12, 2.4, 0.12), STEEL)
		kit.shape(&"cone", at + Vector3(0, SLAB + 1.7, 0), Vector3(1.15, 1.7, 1.15), Color(0.62, 0.34, 0.16), Basis(Vector3.RIGHT, PI))
		kit.solid(at + Vector3(0, SLAB + 0.35, 0), Vector3(1.4, 0.6, 0.8), Color(0.75, 0.76, 0.78))


static func _gallery(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"plaster", CREAM, half, 0.2)
	_bays(kit, color.lerp(Color(1.0, 0.9, 0.7), 0.5), half, 7, Vector2(0.52, 3.2), SLAB + 0.25, -0.12, CREAM, 0.42)
	for face: int in 4:
		kit.neon(Vector3(0, SLAB + 0.1, 0.12), Vector3(half * 2.0, 0.06, 0.05), color, TowerKit.side(face, half))


static func _robots(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"corrugated", color.lerp(Color(0.8, 0.8, 0.8), 0.45), half, 0.9)
	_bays(kit, color.lerp(Color.WHITE, 0.4), half - 0.7, 4, Vector2(0.7, 2.4), SLAB + 0.9, -0.15, STEEL, 0.25)
	# Bandes de danger au bord du balcon, et le personnel qui prend l'air.
	var marks: int = 16
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for mark: int in marks:
			kit.solid(Vector3((float(mark) - float(marks - 1) * 0.5) * half * 2.0 / marks, SLAB + 0.12, 0.2),
					Vector3(half * 2.0 / marks, 0.24, 0.1), Color(0.98, 0.78, 0.1) if mark % 2 == 0 else DARK, frame)
		kit.solid(Vector3(0, SLAB + 1.05, 0.2), Vector3(half * 2.0, 0.07, 0.07), STEEL, frame)
	var crew: Array[StringName] = [&"humanoid", &"legs", &"humanoid"]
	for index: int in crew.size():
		var robot: Node3D = RobotModel.build(crew[index], color.lightened(0.1 * index), true)
		robot.position = Vector3((index - 1) * half * 0.6, SLAB, half - 0.2)
		robot.rotation.y = 0.5 - 0.5 * index
		robot.scale = Vector3.ONE * 1.15
		TowerCrown.see_from_afar(robot)
		kit.root.add_child(robot, true)


static func _jungle(kit: TowerKit, color: Color, half: float, props: PropCatalog) -> void:
	_core(kit, &"wood_panels", Color(0.85, 0.75, 0.6), half, 1.7)
	_bays(kit, color.lerp(Color(1.0, 0.9, 0.6), 0.5), half - 1.5, 4, Vector2(0.8, 3.0), SLAB + 0.3, -0.15, Color(0.45, 0.32, 0.2), 0.2)
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		kit.solid(Vector3(0, SLAB + 0.3, 0.1), Vector3(half * 2.0, 0.6, 0.35), Color(0.42, 0.3, 0.2), frame)
		for post: float in [-1.0, 1.0]:
			kit.solid(Vector3(post * (half - 0.12), SLAB + _wall_height() * 0.5, -0.05), Vector3(0.24, _wall_height(), 0.24), Color(0.4, 0.29, 0.19), frame)
		# Lianes qui pendent du bandeau.
		for vine: int in 11:
			var drop: float = 0.5 + fmod(vine * 0.73 + face * 0.41, 1.0) * 1.5
			kit.solid(Vector3((vine - 5) * half * 0.18, HEIGHT - FASCIA - drop * 0.5, 0.1), Vector3(0.16, drop, 0.12), color.darkened(0.15 + 0.03 * (vine % 4)), frame)
		# Hamacs entre deux poteaux.
		for hammock: float in [-0.5, 0.5]:
			var cloth: Color = Color.from_hsv(fmod(0.08 + face * 0.21 + hammock * 0.3, 1.0), 0.7, 0.95)
			for part: int in 5:
				var t: float = (part - 2) * 0.5
				kit.solid(Vector3(hammock * half + t, SLAB + 1.05 + t * t * 0.35, -0.75), Vector3(0.52, 0.06, 0.8), cloth, frame)
	var bush: PropDef = props.find(&"bush") if props != null else null
	if bush == null:
		return
	var spots: Array[Transform3D] = []
	for index: int in 12:
		var spot: Transform3D = TowerKit.side(index % 4, half - 0.05) * Transform3D(Basis.IDENTITY, Vector3((index / 4 - 1) * half * 0.62, SLAB + 0.45, 0))
		spots.append(spot.scaled_local(Vector3.ONE * (0.75 + 0.1 * (index % 3))))
	var hedge: Node3D = PropBuilder.build_row(bush, Color(0, 0, 0, 0), spots, false)
	TowerCrown.see_from_afar(hedge)
	kit.root.add_child(hedge, true)


static func _screens(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"facade_tiles", Color(0.22, 0.22, 0.27), half, 0.25)
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for screen: int in 3:
			var x: float = (screen - 1) * half * 0.66
			var size: Vector2 = Vector2(half * 0.58, _wall_height() - 0.7)
			var y: float = SLAB + _wall_height() * 0.5
			kit.solid(Vector3(x, y, -0.08), Vector3(size.x + 0.2, size.y + 0.2, 0.2), DARK, frame)
			var tint: Color = Color.from_hsv(fmod(color.h + 0.07 * (screen - 1), 1.0), color.s * 0.85, 0.95)
			kit.neon(Vector3(x, y, 0.03), Vector3(size.x, size.y, 0.03), tint.darkened(0.45), frame)
			# Barres et courbes à l'écran.
			for bar: int in 7:
				var tall: float = size.y * (0.15 + 0.7 * absf(sin(bar * 1.3 + screen * 2.1 + face)))
				kit.neon(Vector3(x + (bar - 3) * size.x * 0.125, y - size.y * 0.45 + tall * 0.5, 0.055),
						Vector3(size.x * 0.085, tall, 0.02), tint.lightened(0.35), frame)


static func _stone(kit: TowerKit, color: Color, half: float) -> void:
	var stone: Color = CREAM.lerp(color, 0.18)
	_core(kit, &"plaster", stone.darkened(0.12), half, 0.75)
	_bays(kit, Color(1.0, 0.86, 0.6), half - 0.6, 5, Vector2(0.5, 3.0), SLAB + 0.3, -0.12, stone.darkened(0.05), 0.4)
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for column: int in 6:
			var x: float = (column - 2.5) * half * 0.38
			var spot: Vector3 = frame * Vector3(x, SLAB + _wall_height() * 0.5, -0.2)
			kit.shape(&"cylinder", spot, Vector3(0.62, _wall_height(), 0.62), stone)
			for end: float in [SLAB + 0.15, HEIGHT - FASCIA - 0.15]:
				kit.solid(Vector3(x, end, -0.2), Vector3(0.85, 0.3, 0.85), stone.lightened(0.05), frame)


static func _servers(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"facade_tiles", Color(0.17, 0.18, 0.22), half, 0.25)
	var racks: int = 6
	var step: float = half * 2.0 / racks
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for rack: int in racks:
			var x: float = (float(rack) - float(racks - 1) * 0.5) * step
			kit.solid(Vector3(x, SLAB + _wall_height() * 0.5, -0.05), Vector3(step * 0.86, _wall_height() - 0.3, 0.3), Color(0.07, 0.08, 0.1), frame)
			for unit: int in 8:
				var y: float = SLAB + 0.5 + unit * (_wall_height() - 0.8) / 7.5
				kit.solid(Vector3(x, y, 0.11), Vector3(step * 0.76, 0.3, 0.05), Color(0.2, 0.22, 0.26), frame)
				var seed_value: float = absf(sin(rack * 12.9 + unit * 78.2 + face * 37.7)) * 4.0
				var tint: Color = color if seed_value > 1.0 else Color(1.0, 0.45, 0.2)
				kit.neon(Vector3(x - step * 0.24, y, 0.15), Vector3(0.16, 0.1, 0.03), tint, frame)
				kit.neon(Vector3(x + step * 0.1, y, 0.15), Vector3(step * 0.3 * (0.3 + fmod(seed_value, 1.0) * 0.7), 0.06, 0.03), tint.lightened(0.2), frame)


static func _arcade(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"painted_plaster", color.lerp(Color.WHITE, 0.3), half, 0.25)
	var panels: int = 6
	var step: float = half * 2.0 / panels
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for panel: int in panels:
			var x: float = (float(panel) - float(panels - 1) * 0.5) * step
			var tint: Color = Color.from_hsv(fmod(color.h + panel * 0.17 + face * 0.08, 1.0), 0.75, 0.95)
			kit.solid(Vector3(x, SLAB + _wall_height() * 0.5, -0.12), Vector3(step * 0.94, _wall_height(), 0.24), tint, frame)
			kit.pane(Vector3(x, SLAB + 1.9, 0.02), Vector3(step * 0.55, 1.7, 0.06), Color(1.0, 0.9, 0.6), frame)
		# Guirlande d'ampoules.
		for bulb: int in 15:
			var t: float = (float(bulb) - 7.0) / 7.0
			kit.neon(Vector3(t * half, HEIGHT - FASCIA - 0.35 - 0.35 * absf(sin(t * PI * 1.5)), 0.3), Vector3.ONE * 0.2,
					Color(1.0, 0.92, 0.55) if bulb % 2 == 0 else color.lightened(0.3), frame)
	TowerCrown.ferris_wheel(kit, color, half)


static func _capsules(kit: TowerKit, color: Color, half: float) -> void:
	_core(kit, &"painted_plaster", Color(0.96, 0.95, 0.96), half, 0.25)
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		for capsule: int in 10:
			var x: float = (capsule % 5 - 2) * half * 0.38
			var y: float = SLAB + 1.05 + (capsule / 5) * 1.85
			var turn: Basis = frame.basis * Basis(Vector3.RIGHT, PI * 0.5)
			kit.shape(&"cylinder", frame * Vector3(x, y, -0.05), Vector3(1.55, 0.5, 1.55), Color(0.85, 0.86, 0.9), turn)
			var lit: bool = (capsule * 3 + face) % 4 != 0
			kit.shape(&"cylinder", frame * Vector3(x, y, 0.2), Vector3(1.2, 0.08, true), color if lit else color.darkened(0.65), turn, lit)


## Étage en construction : dalle, poteaux, croix de charpente et bâche.
static func scaffold(index: int) -> Node3D:
	var kit: TowerKit = TowerKit.create("Scaffold")
	var half: float = width(index) * 0.5
	var steel: Color = Color(0.85, 0.42, 0.16)
	_slab(kit, half)
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, half)
		var bays: int = 4
		var step: float = half * 2.0 / bays
		for post: int in bays + 1:
			var x: float = (post - bays * 0.5) * step
			kit.solid(Vector3(x, SLAB + (HEIGHT - SLAB) * 0.5, -0.2), Vector3(0.24, HEIGHT - SLAB, 0.24), steel, frame)
		kit.solid(Vector3(0, HEIGHT - 0.12, -0.2), Vector3(half * 2.0, 0.24, 0.24), steel, frame)
		for bay: int in bays:
			var left: float = (bay - bays * 0.5) * step
			var flip: bool = (bay + face) % 2 == 0
			kit.beam(frame * Vector3(left, SLAB if flip else HEIGHT, -0.2), frame * Vector3(left + step, HEIGHT if flip else SLAB, -0.2), 0.12, steel.darkened(0.15))
		# Garde-corps orange de chantier.
		kit.solid(Vector3(0, SLAB + 1.0, 0.12), Vector3(half * 2.0, 0.08, 0.04), Color(1.0, 0.55, 0.1), frame)
		kit.solid(Vector3(0, SLAB + 0.55, 0.12), Vector3(half * 2.0, 0.08, 0.04), Color(1.0, 0.55, 0.1), frame)
		for lamp: float in [-0.7, 0.7]:
			kit.neon(Vector3(lamp * half, SLAB + 1.15, 0.14), Vector3.ONE * 0.18, Color(1.0, 0.6, 0.1), frame)
	kit.solid(Vector3(half * 0.3, SLAB + 0.5, half * 0.2), Vector3(2.2, 1.0, 1.4), Color(0.72, 0.55, 0.36))
	kit.solid(Vector3(-half * 0.4, SLAB + 0.35, -half * 0.1), Vector3(1.6, 0.7, 2.4), Color(0.6, 0.6, 0.62))
	return kit.finish()


## Toit provisoire, tant que l'étage du dessus n'existe pas.
static func roof(index: int) -> Node3D:
	var kit: TowerKit = TowerKit.create("Roof")
	var half: float = width(index) * 0.5
	kit.wall(&"concrete", Vector3(0, 0.2, 0), Vector3(half * 2.0 + 0.5, 0.4, half * 2.0 + 0.5), CONCRETE.darkened(0.1))
	for face: int in 4:
		kit.solid(Vector3(0, 0.75, 0.05), Vector3(half * 2.0 + 0.4, 0.7, 0.2), CONCRETE.darkened(0.05), TowerKit.side(face, half))
	for bar: int in 12:
		var spot: Transform3D = TowerKit.side(bar % 4, half - 0.5)
		kit.solid(Vector3((bar / 4 - 1) * half * 0.7, 1.0, 0), Vector3(0.07, 1.5, 0.07), Color(0.55, 0.35, 0.22), spot)
	kit.solid(Vector3(-half * 0.35, 1.1, -half * 0.2), Vector3(3.0, 1.5, 2.2), Color(0.6, 0.62, 0.65))
	return kit.finish()
