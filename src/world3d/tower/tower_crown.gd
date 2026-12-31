class_name TowerCrown
extends RefCounted
## Les morceaux de bravoure du Gratte-Cloud : grande roue, parabole, télescope,
## et ce qui trône au sommet (héliport, pigeon doré, fusée).

const WHITE: Color = Color(0.94, 0.95, 0.97)
const STEEL: Color = Color(0.45, 0.47, 0.52)
const GOLD: Color = Color(1.0, 0.76, 0.2)
const PIGEON_HEIGHT: float = 12.0
const FAR: float = 400.0


## Les petits décors disparaissent de loin ; sur la tour, on veut les voir d'en bas.
static func see_from_afar(node: Node) -> void:
	var instance: GeometryInstance3D = node as GeometryInstance3D
	if instance != null:
		instance.visibility_range_end = FAR
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		see_from_afar(child)


## Grande roue accrochée à la façade est ; `TowerSite` la fait tourner.
static func ferris_wheel(kit: TowerKit, color: Color, half: float) -> void:
	var radius: float = 4.6
	var hub: Vector3 = Vector3(half + 1.9, 3.4, half * 0.35)
	kit.solid(Vector3(half + 1.0, hub.y, hub.z), Vector3(2.0, 0.5, 0.5), STEEL)
	var wheel: TowerKit = TowerKit.create("FerrisWheel")
	var spokes: int = 12
	for spoke: int in spokes:
		var from: float = TAU * spoke / spokes
		var to: float = TAU * (spoke + 1) / spokes
		var rim: Vector3 = Vector3(0, sin(from), cos(from)) * radius
		var next: Vector3 = Vector3(0, sin(to), cos(to)) * radius
		wheel.beam(Vector3.ZERO, rim, 0.09, WHITE)
		wheel.beam(rim, next, 0.2, color)
		wheel.neon(rim + Vector3(0.14, 0, 0), Vector3.ONE * 0.26, Color(1.0, 0.92, 0.55))
		wheel.solid(rim * 1.1, Vector3(1.0, 0.9, 0.9), Color.from_hsv(float(spoke) / spokes, 0.65, 0.95))
	wheel.finish()
	wheel.root.position = hub
	kit.root.add_child(wheel.root)


static func dish(kit: TowerKit, color: Color, half: float) -> void:
	var tilt: Basis = Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, deg_to_rad(58.0))
	var center: Vector3 = Vector3(-half * 0.3, 2.7, half + 1.5)
	kit.shape(&"cone", center, Vector3(5.4, 1.5, 5.4), WHITE, tilt * Basis(Vector3.RIGHT, PI))
	kit.shape(&"cylinder", center + tilt * Vector3(0, 0.78, 0), Vector3(5.2, 0.05, 5.2), WHITE.darkened(0.12), tilt)
	kit.beam(center, center + tilt * Vector3(0, 2.6, 0), 0.12, STEEL)
	kit.shape(&"sphere", center + tilt * Vector3(0, 2.6, 0), Vector3(0.5, 0.5, 0.5), color, Basis.IDENTITY, true)
	kit.solid(Vector3(-half * 0.3, 2.4, half + 0.4), Vector3(0.7, 0.7, 1.6), STEEL)


static func telescope(kit: TowerKit, color: Color, half: float) -> void:
	kit.shape(&"sphere", Vector3(half * 0.35, 2.6, half + 0.1), Vector3(4.6, 4.6, 4.6), WHITE)
	var aim: Basis = Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, deg_to_rad(62.0))
	var eye: Vector3 = Vector3(half * 0.35, 2.7, half + 1.0)
	kit.shape(&"cylinder", eye + aim * Vector3(0, 2.2, 0), Vector3(1.5, 4.4, 1.5), Color(0.2, 0.22, 0.28), aim)
	kit.shape(&"cylinder", eye + aim * Vector3(0, 4.3, 0), Vector3(1.9, 0.7, 1.9), color, aim)
	kit.shape(&"cylinder", eye + aim * Vector3(0, 4.68, 0), Vector3(1.5, 0.06, 1.5), Color(0.5, 0.8, 1.0), aim, true)


static func summit(kit: TowerKit, option: TowerOptionDef, half: float, top: float, props: PropCatalog) -> void:
	kit.wall(&"concrete", Vector3(0, top + 0.2, 0), Vector3(half * 2.0 + 0.8, 0.4, half * 2.0 + 0.8), Color(0.7, 0.7, 0.7))
	match option.look:
		&"helipad":
			_helipad(kit, option.color, half, top + 0.4)
		&"pigeon":
			_pigeon(kit, half, top + 0.4, props)
		&"rocket":
			_rocket(kit, half, top + 0.4)


static func _helipad(kit: TowerKit, color: Color, half: float, y: float) -> void:
	kit.shape(&"cylinder", Vector3(0, y + 1.0, 0), Vector3(half * 1.3, 2.0, half * 1.3), STEEL)
	kit.shape(&"cylinder", Vector3(0, y + 2.2, 0), Vector3(half * 3.0, 0.45, half * 3.0), Color(0.24, 0.26, 0.3))
	kit.shape(&"cylinder", Vector3(0, y + 2.44, 0), Vector3(half * 2.3, 0.04, half * 2.3), color)
	kit.shape(&"cylinder", Vector3(0, y + 2.47, 0), Vector3(half * 2.0, 0.04, half * 2.0), Color(0.24, 0.26, 0.3))
	for bar: Array in [[Vector3(-1.1, 0, 0), Vector3(0.6, 0.05, 3.6)], [Vector3(1.1, 0, 0), Vector3(0.6, 0.05, 3.6)], [Vector3.ZERO, Vector3(2.2, 0.05, 0.6)]]:
		kit.solid((bar[0] as Vector3) + Vector3(0, y + 2.52, 0), bar[1], WHITE)
	for lamp: int in 16:
		var angle: float = TAU * lamp / 16.0
		kit.neon(Vector3(cos(angle), 0, sin(angle)) * half * 1.46 + Vector3(0, y + 2.5, 0), Vector3.ONE * 0.28, Color(1.0, 0.85, 0.3) if lamp % 2 == 0 else color)
	# La manche à air : le seul équipement livré à temps.
	kit.beam(Vector3(half * 1.2, y + 2.4, -half * 0.6), Vector3(half * 1.2, y + 6.6, -half * 0.6), 0.14, WHITE)
	for ring: int in 5:
		var girth: float = 0.8 - ring * 0.1
		kit.shape(&"cylinder", Vector3(half * 1.2 + 0.5 + ring * 0.6, y + 6.2 - ring * 0.12, -half * 0.6), Vector3(girth, 0.6, girth),
				Color(0.95, 0.35, 0.1) if ring % 2 == 0 else WHITE, Basis(Vector3.FORWARD, PI * 0.5 + 0.2))


static func _pigeon(kit: TowerKit, half: float, y: float, props: PropCatalog) -> void:
	kit.wall(&"plaster", Vector3(0, y + 0.8, 0), Vector3(half * 1.3, 1.6, half * 1.3), Color(0.93, 0.9, 0.82))
	for face: int in 4:
		kit.neon(Vector3(0, y + 0.2, 0.05), Vector3(half * 1.3, 0.1, 0.05), GOLD, TowerKit.side(face, half * 0.65))
	var def: PropDef = props.find(&"pigeon") if props != null else null
	if def == null:
		return
	var bird: Node3D = PropBuilder.build(def, Color(0, 0, 0, 0), false)
	bird.name = "GoldenPigeon"
	var box: AABB = def.bounds()
	bird.scale = Vector3.ONE * PIGEON_HEIGHT / maxf(box.size.y, 0.05)
	bird.position = Vector3(0, y + 1.6 - box.position.y * bird.scale.y, 0)
	# De trois quarts : on reconnaît le bec depuis la rue.
	bird.rotation.y = deg_to_rad(38.0)
	gild(bird)
	see_from_afar(bird)
	kit.root.add_child(bird)


## Couvre un décor d'or (ce n'est pas du vrai, le comptable a insisté).
static func gild(node: Node) -> void:
	var instance: MeshInstance3D = node as MeshInstance3D
	if instance != null:
		instance.material_override = gold()
	for child: Node in node.get_children():
		gild(child)


static func gold() -> StandardMaterial3D:
	var metal: StandardMaterial3D = StandardMaterial3D.new()
	metal.albedo_color = GOLD
	metal.metallic = 0.75
	metal.roughness = 0.28
	metal.emission_enabled = true
	metal.emission = Color(0.9, 0.55, 0.1)
	metal.emission_energy_multiplier = 0.18
	return metal


static func _rocket(kit: TowerKit, half: float, y: float) -> void:
	kit.shape(&"cylinder", Vector3(0, y + 0.5, 0), Vector3(half * 1.5, 1.0, half * 1.5), Color(0.3, 0.32, 0.36))
	kit.shape(&"cone", Vector3(0, y + 2.0, 0), Vector3(2.6, 2.4, 2.6), Color(0.25, 0.26, 0.3))
	kit.shape(&"cylinder", Vector3(0, y + 7.4, 0), Vector3(3.2, 9.0, 3.2), WHITE)
	kit.shape(&"cylinder", Vector3(0, y + 4.6, 0), Vector3(3.26, 1.0, 3.26), Color(0.9, 0.22, 0.2))
	kit.shape(&"cylinder", Vector3(0, y + 10.4, 0), Vector3(3.26, 0.7, 3.26), Color(0.9, 0.22, 0.2))
	kit.shape(&"cone", Vector3(0, y + 13.9, 0), Vector3(3.2, 4.0, 3.2), Color(0.9, 0.22, 0.2))
	kit.shape(&"cylinder", Vector3(0, y + 8.6, 1.58), Vector3(1.3, 0.2, 1.3), STEEL, Basis(Vector3.RIGHT, PI * 0.5))
	kit.shape(&"cylinder", Vector3(0, y + 8.6, 1.66), Vector3(1.0, 0.2, 1.0), Color(0.45, 0.8, 1.0), Basis(Vector3.RIGHT, PI * 0.5), true)
	for fin: int in 4:
		var turn: Basis = Basis(Vector3.UP, PI * 0.5 * fin + PI * 0.25)
		kit.solid(Vector3(2.1, y + 3.4, 0), Vector3(1.6, 2.8, 0.22), Color(0.9, 0.22, 0.2), Transform3D(turn, Vector3.ZERO))
	# Portique de lancement.
	for leg: float in [-0.7, 0.7]:
		kit.beam(Vector3(-3.4, y + 1.0, leg), Vector3(-3.4, y + 14.0, leg), 0.2, Color(0.95, 0.6, 0.15))
	for rung: int in 7:
		var low: float = y + 1.4 + rung * 1.9
		kit.beam(Vector3(-3.4, low, -0.7), Vector3(-3.4, low + 1.9, 0.7), 0.1, Color(0.95, 0.6, 0.15))
	for arm: float in [5.4, 10.4]:
		kit.beam(Vector3(-3.4, y + arm, 0), Vector3(-1.6, y + arm, 0), 0.25, STEEL)
