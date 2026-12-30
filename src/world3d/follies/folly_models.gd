class_name FollyModels
extends RefCounted
## Les mégaprojets (Folies) tels qu'on les voit dehors. Chaque Folie achetée
## laisse une trace dans la rue ou au-dessus. Repère : la rue.

const GOLD: Color = Color(1.0, 0.76, 0.2)
const WHITE: Color = Color(0.94, 0.95, 0.97)
const DARK: Color = Color(0.12, 0.13, 0.16)
const STEEL: Color = Color(0.45, 0.47, 0.52)

## Où se trouve chaque Folie (repère de la rue).
const SPOTS: Dictionary[StringName, Vector3] = {
	&"wei_hotline": Vector3(-38.4, 0.05, 7.9),
	&"founder_statue": Vector3(-65.6, 0.05, -7.6),
	&"prompt_school": Vector3(-20.5, 0, -30.5),
	&"brussels_lobbyist": Vector3(75.2, 0.05, -8.0),
	&"server_bunker": Vector3(-9.5, 0, -33.0),
	&"garden_reactor": Vector3(-20.0, 0, -40.0),
	&"overlink": Vector3(0, 95.0, -40.0),
	&"buy_pioupiou": Vector3(-14.0, 13.0, -17.0),
	&"moon_datacenter": Vector3(-95.0, 85.0, -120.0),
	&"agent_swarm": Vector3(-6.0, 11.0, -6.0),
	&"buy_roucoule": Vector3(-34.0, 6.85, -9.7),
	&"chip_fab": Vector3(-42.0, 0, -36.0),
	&"agi_announcement": Vector3(0, 34.0, -8.0),
}


## Décor d'une Folie (null si elle n'a rien à montrer).
static func build(id: StringName, props: PropCatalog) -> Node3D:
	if not SPOTS.has(id):
		return null
	var kit: TowerKit = TowerKit.create("Folly_%s" % id)
	match id:
		&"wei_hotline":
			_phone_booth(kit)
		&"founder_statue":
			_statue(kit)
		&"prompt_school":
			_school(kit)
		&"brussels_lobbyist":
			_embassy(kit)
		&"server_bunker":
			_bunker(kit)
		&"garden_reactor":
			_reactor(kit)
		&"overlink":
			_satellites(kit)
		&"buy_pioupiou":
			_balloon(kit, props)
		&"moon_datacenter":
			_moon(kit)
		&"agent_swarm":
			_swarm(kit)
		&"buy_roucoule":
			_pigeon_office(kit, props)
		&"chip_fab":
			_chip_fab(kit)
		&"agi_announcement":
			_airship(kit)
	kit.finish()
	kit.root.position = SPOTS[id]
	if id == &"buy_roucoule":
		kit.root.scale = Vector3.ONE * 1.8 # il voit grand
	return kit.root


## Cabine rouge qui ne sert qu'à appeler Wei.
static func _phone_booth(kit: TowerKit) -> void:
	var red: Color = Color(0.82, 0.12, 0.12)
	kit.solid(Vector3(0, 0.1, 0), Vector3(1.1, 0.2, 1.1), red.darkened(0.3))
	kit.solid(Vector3(0, 2.45, 0), Vector3(1.1, 0.3, 1.1), red)
	kit.solid(Vector3(0, 2.68, 0), Vector3(0.8, 0.18, 0.8), red)
	for corner: int in 4:
		kit.solid(Vector3(0.48 if corner % 2 == 0 else -0.48, 1.25, 0.48 if corner < 2 else -0.48), Vector3(0.12, 2.2, 0.12), red)
	for face: int in 4:
		var frame: Transform3D = TowerKit.side(face, 0.48)
		if face != 2:
			kit.pane(Vector3(0, 1.3, -0.02), Vector3(0.84, 1.9, 0.03), Color(1.0, 0.9, 0.7), frame)
			for bar: int in 3:
				kit.solid(Vector3(0, 0.8 + bar * 0.5, 0.0), Vector3(0.84, 0.04, 0.05), red, frame)
		kit.text("ALLÔ WEI ?", Vector3(0, 2.46, 0.08), 0.2, Color(1, 0.95, 0.8), 0.95, frame)


## Quatre mètres de fondateur en cartes graphiques dorées.
static func _statue(kit: TowerKit) -> void:
	kit.wall(&"concrete", Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 1.7), Color(0.85, 0.83, 0.78))
	kit.text("À MOI-MÊME", Vector3(0, 0.55, 0.87), 0.24, GOLD.darkened(0.45), 1.8)
	var cards: Array[Transform3D] = [
		Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.32, 1.65, 0)), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.32, 1.65, 0)),
		Transform3D(Basis.IDENTITY, Vector3(0, 2.6, 0)), Transform3D(Basis.IDENTITY, Vector3(0, 3.12, 0)), Transform3D(Basis.IDENTITY, Vector3(0, 3.64, 0)),
		Transform3D(Basis(Vector3.BACK, 1.15), Vector3(-0.95, 2.95, 0.1)), Transform3D(Basis(Vector3.BACK, 0.75), Vector3(1.15, 4.15, 0.1)),
	]
	for card: Transform3D in cards:
		kit.solid(Vector3.ZERO, Vector3(1.4, 0.46, 0.4), GOLD, card)
		kit.solid(Vector3(0, 0, 0.21), Vector3(1.3, 0.38, 0.03), GOLD.darkened(0.45), card)
		for fan: float in [-0.4, 0.4]:
			kit.shape(&"cylinder", card * Vector3(fan, 0, 0.24), Vector3(0.34, 0.05, 0.34), GOLD.lightened(0.25), card.basis * Basis(Vector3.RIGHT, PI * 0.5))
			kit.shape(&"cylinder", card * Vector3(fan, 0, 0.27), Vector3(0.1, 0.05, 0.1), GOLD.darkened(0.3), card.basis * Basis(Vector3.RIGHT, PI * 0.5))
	kit.shape(&"sphere", Vector3(0, 4.35, 0), Vector3(0.78, 0.86, 0.78), GOLD)
	kit.neon(Vector3(-0.15, 4.42, 0.36), Vector3(0.12, 0.07, 0.05), Color(0.4, 1.0, 0.7))
	kit.neon(Vector3(0.15, 4.42, 0.36), Vector3(0.12, 0.07, 0.05), Color(0.4, 1.0, 0.7))
	# Il montre l'avenir du doigt (c'est-à-dire le kebab).
	kit.shape(&"sphere", Vector3(1.68, 4.66, 0.1), Vector3(0.34, 0.34, 0.34), GOLD)


static func _school(kit: TowerKit) -> void:
	kit.wall(&"red_brick", Vector3(0, 2.0, 0), Vector3(9.0, 4.0, 5.0), Color(1, 0.95, 0.9))
	kit.solid(Vector3(0, 4.15, 0), Vector3(9.5, 0.3, 5.5), WHITE)
	kit.wall(&"red_brick", Vector3(0, 5.3, 0.8), Vector3(2.4, 2.4, 2.4), Color(1, 0.95, 0.9))
	kit.shape(&"cone", Vector3(0, 7.2, 0.8), Vector3(3.6, 1.6, 3.6), Color(0.35, 0.4, 0.5), Basis(Vector3.UP, PI * 0.25))
	kit.shape(&"cylinder", Vector3(0, 5.5, 2.05), Vector3(1.3, 0.1, 1.3), WHITE, Basis(Vector3.RIGHT, PI * 0.5))
	kit.solid(Vector3(0, 5.66, 2.12), Vector3(0.08, 0.4, 0.04), DARK)
	kit.solid(Vector3(0.16, 5.5, 2.12), Vector3(0.36, 0.08, 0.04), DARK)
	for window: int in 4:
		kit.pane(Vector3((window - 1.5) * 2.2 + (0.35 if window > 1 else -0.35), 1.9, 2.53), Vector3(1.3, 1.6, 0.05), Color(1.0, 0.88, 0.55))
	kit.solid(Vector3(0, 1.1, 2.53), Vector3(1.3, 2.2, 0.08), Color(0.2, 0.45, 0.35))
	kit.solid(Vector3(0, 3.45, 2.55), Vector3(6.6, 0.85, 0.08), Color(0.13, 0.3, 0.24))
	kit.text("ÉCOLE 42 PROMPTS", Vector3(0, 3.45, 2.61), 0.62, WHITE, 6.2)


static func _embassy(kit: TowerKit) -> void:
	kit.shape(&"cylinder", Vector3(0, 2.6, 0), Vector3(0.12, 5.2, 0.12), WHITE)
	for fold: int in 5:
		kit.solid(Vector3(0.32 + fold * 0.42, 4.5, sin(fold * 1.4) * 0.07), Vector3(0.44, 1.3, 0.04), Color(0.05, 0.2, 0.62).lightened(0.04 * (fold % 2)))
	for star: int in 12:
		var angle: float = TAU * star / 12.0
		kit.neon(Vector3(1.16 + cos(angle) * 0.42, 4.5 + sin(angle) * 0.42, 0.13), Vector3(0.09, 0.09, 0.02), Color(1.0, 0.84, 0.1))
	kit.solid(Vector3(0.7, 0.95, 0.35), Vector3(1.5, 0.7, 0.06), Color(0.1, 0.2, 0.5))
	kit.solid(Vector3(0.7, 0.4, 0.35), Vector3(0.1, 0.8, 0.06), STEEL)
	kit.text("GUICHET LOBBYING\nun dossier à la fois", Vector3(0.7, 0.95, 0.39), 0.17, WHITE, 1.4)


static func _bunker(kit: TowerKit) -> void:
	kit.shape(&"sphere", Vector3(0, 0, 0), Vector3(8.4, 6.2, 8.4), Color(0.5, 0.53, 0.46))
	kit.wall(&"concrete", Vector3(0, 1.3, 3.4), Vector3(3.8, 2.6, 2.4), Color(0.72, 0.73, 0.68))
	kit.shape(&"cylinder", Vector3(0, 1.25, 4.62), Vector3(2.1, 0.25, 2.1), STEEL, Basis(Vector3.RIGHT, PI * 0.5))
	for spoke: int in 3:
		kit.solid(Vector3.ZERO, Vector3(1.3, 0.12, 0.12), Color(0.8, 0.15, 0.12), Transform3D(Basis(Vector3.BACK, PI / 3.0 * spoke), Vector3(0, 1.25, 4.8)))
	for stripe: int in 9:
		kit.solid(Vector3((stripe - 4) * 0.42, 2.45, 4.63), Vector3(0.42, 0.26, 0.05), Color(1.0, 0.8, 0.1) if stripe % 2 == 0 else DARK)
	kit.shape(&"cylinder", Vector3(1.6, 3.2, 0.4), Vector3(0.4, 1.4, 0.4), STEEL)
	kit.neon(Vector3(1.6, 4.0, 0.4), Vector3.ONE * 0.24, Color(1.0, 0.2, 0.1))


## Tour de refroidissement façon carte postale, voisins qui brillent en option.
static func _reactor(kit: TowerKit) -> void:
	var rings: int = 9
	var tall: float = 13.0
	for ring: int in rings:
		var t: float = float(ring) / (rings - 1)
		var girth: float = 7.6 - 5.2 * t + 3.6 * t * t
		kit.shape(&"cylinder", Vector3(0, (ring + 0.5) * tall / rings, 0), Vector3(girth, tall / rings + 0.05, girth),
				Color(0.86, 0.86, 0.83) if ring != 6 else Color(0.85, 0.25, 0.2))
	kit.shape(&"cylinder", Vector3(0, tall + 0.03, 0), Vector3(5.2, 0.1, 5.2), Color(0.45, 1.0, 0.4), Basis.IDENTITY, true)
	kit.shape(&"cylinder", Vector3(5.6, 1.5, 0.6), Vector3(4.2, 3.0, 4.2), Color(0.8, 0.8, 0.78))
	kit.shape(&"sphere", Vector3(5.6, 3.0, 0.6), Vector3(4.2, 3.2, 4.2), Color(0.8, 0.8, 0.78))
	kit.text("CENTRALE DE JARDIN\nne pas arroser", Vector3(5.6, 1.7, 2.75), 0.5, Color(0.2, 0.25, 0.2), 3.4)
	for lamp: int in 6:
		var angle: float = TAU * lamp / 6.0
		kit.neon(Vector3(cos(angle) * 4.0, 0.3, sin(angle) * 4.0), Vector3(0.3, 0.6, 0.3), Color(0.4, 1.0, 0.35))


## Petit train de satellites, bien rangés, qui dessinent presque un logo.
static func _satellites(kit: TowerKit) -> void:
	for index: int in 14:
		var at: Vector3 = Vector3((index - 6.5) * 6.0, sin(index * 0.55) * 3.0, cos(index * 0.4) * 5.0)
		kit.neon(at, Vector3(0.7, 0.35, 0.35), Color(0.95, 0.98, 1.0))
		kit.solid(at + Vector3(0, 0, 0.9), Vector3(0.5, 0.05, 1.4), Color(0.25, 0.4, 0.8))
		kit.solid(at - Vector3(0, 0, 0.9), Vector3(0.5, 0.05, 1.4), Color(0.25, 0.4, 0.8))


## Pigeon bleu gonflable, amarré au canard.
static func _balloon(kit: TowerKit, props: PropCatalog) -> void:
	kit.beam(Vector3(0, -0.4, 0), Vector3(-4.0, -12.6, 0.6), 0.05, WHITE)
	var bird: Node3D = _bird(props, 6.5)
	if bird == null:
		return
	var vinyl: StandardMaterial3D = StandardMaterial3D.new()
	vinyl.albedo_color = Color(0.3, 0.68, 1.0)
	vinyl.roughness = 0.22
	_paint(bird, vinyl)
	bird.rotation.y = deg_to_rad(40.0)
	kit.root.add_child(bird)


## La Lune, équipée : quelques baies clignotent dans la mer de la Tranquillité.
static func _moon(kit: TowerKit) -> void:
	kit.shape(&"sphere", Vector3.ZERO, Vector3(17.0, 17.0, 17.0), Color(0.86, 0.86, 0.8), Basis.IDENTITY, true)
	var toward: Basis = Basis.looking_at(-SPOTS[&"moon_datacenter"].normalized(), Vector3.UP)
	for crater: Vector3 in [Vector3(-3.5, 3.0, 2.6), Vector3(3.8, -2.6, 3.2), Vector3(1.2, 4.6, 1.8), Vector3(-2.0, -4.2, 2.2)]:
		var out: Vector3 = Vector3(crater.x, crater.y, -sqrt(maxf(0.0, 72.0 - crater.x * crater.x - crater.y * crater.y)))
		kit.shape(&"sphere", toward * (out * 0.965), Vector3(crater.z, crater.z, crater.z), Color(0.7, 0.7, 0.66), Basis.IDENTITY, true)
	for rack: int in 12:
		var x: float = (rack % 4 - 1.5) * 0.9
		var y: float = (rack / 4 - 1) * 0.9
		kit.neon(Vector3(x, y, -8.6), Vector3(0.6, 0.55, 0.3), [Color(0.2, 1.0, 0.5), Color(0.3, 0.7, 1.0), Color(1.0, 0.35, 0.25)][(rack * 5) % 3],
				Transform3D(toward, Vector3.ZERO))


## Une nuée de petits agents volants (les autres font du télétravail).
static func _swarm(kit: TowerKit) -> void:
	for index: int in 40:
		var angle: float = index * 2.4
		var reach: float = 2.0 + fmod(index * 1.7, 9.0)
		var at: Vector3 = Vector3(cos(angle) * reach, sin(index * 1.3) * 2.2, sin(angle) * reach * 0.55)
		kit.solid(at, Vector3(0.34, 0.16, 0.34), Color(0.2, 0.22, 0.28))
		kit.neon(at + Vector3(0, 0, 0.18), Vector3(0.16, 0.08, 0.04), Color(0.4, 1.0, 0.6) if index % 5 != 0 else Color(1.0, 0.4, 0.3))
		for rotor: int in 2:
			kit.solid(at + Vector3(0.24 if rotor == 0 else -0.24, 0.12, 0), Vector3(0.36, 0.02, 0.08), WHITE)


## Le bureau du « Chief Rou Officer », sur la gouttière du kebab.
static func _pigeon_office(kit: TowerKit, props: PropCatalog) -> void:
	var wood: Color = Color(0.5, 0.32, 0.18)
	kit.solid(Vector3(0, 0.62, 0.3), Vector3(1.7, 0.1, 0.8), wood)
	for leg: float in [-0.75, 0.75]:
		kit.solid(Vector3(leg, 0.3, 0.3), Vector3(0.1, 0.6, 0.7), wood.darkened(0.2))
	kit.solid(Vector3(0.45, 0.86, 0.25), Vector3(0.5, 0.36, 0.04), DARK)
	kit.neon(Vector3(0.45, 0.86, 0.22), Vector3(0.44, 0.3, 0.02), Color(0.5, 0.8, 1.0))
	kit.solid(Vector3(0, 0.36, 0.73), Vector3(1.6, 0.4, 0.05), GOLD)
	kit.text("CHIEF ROU OFFICER", Vector3(0, 0.36, 0.77), 0.24, DARK, 1.5)
	var boss: Node3D = _bird(props, 1.0)
	if boss != null:
		boss.position = Vector3(-0.38, boss.position.y + 0.67, 0.3)
		kit.root.add_child(boss)


static func _chip_fab(kit: TowerKit) -> void:
	kit.wall(&"corrugated", Vector3(0, 4.5, 0), Vector3(20.0, 9.0, 9.0), Color(0.82, 0.88, 0.95))
	for tooth: int in 5:
		kit.solid(Vector3((tooth - 2) * 4.0, 9.7, 0), Vector3(3.2, 1.4, 9.0), Color(0.6, 0.66, 0.74))
		kit.pane(Vector3((tooth - 2) * 4.0, 9.8, 4.53), Vector3(2.8, 1.0, 0.06), Color(0.55, 0.85, 1.0))
	for stack: float in [-7.5, -4.5]:
		kit.shape(&"cylinder", Vector3(stack, 13.0, -2.0), Vector3(1.5, 14.0, 1.5), WHITE)
		for band: int in 2:
			kit.shape(&"cylinder", Vector3(stack, 17.0 + band * 1.8, -2.0), Vector3(1.55, 0.8, 1.55), Color(0.85, 0.2, 0.2))
	# La puce géante sur le toit : 3 nm, à l'échelle 1 milliard.
	kit.solid(Vector3(4.0, 13.4, 0.5), Vector3(5.6, 5.6, 0.5), DARK)
	kit.solid(Vector3(4.0, 13.4, 0.8), Vector3(3.6, 3.6, 0.2), Color(0.3, 0.62, 0.5))
	for pin: int in 7:
		for edge: float in [-1.0, 1.0]:
			kit.solid(Vector3(4.0 + (pin - 3) * 0.72, 13.4 + edge * 3.05, 0.5), Vector3(0.3, 0.6, 0.2), GOLD)
			kit.solid(Vector3(4.0 + edge * 3.05, 13.4 + (pin - 3) * 0.72, 0.5), Vector3(0.6, 0.3, 0.2), GOLD)
	kit.text("3 NM\n(au cutter)", Vector3(4.0, 13.4, 0.92), 1.0, WHITE, 3.2)


## Dirigeable publicitaire qui fait des ronds au-dessus de la rue.
static func _airship(kit: TowerKit) -> void:
	kit.shape(&"sphere", Vector3.ZERO, Vector3(6.4, 19.0, 6.4), Color(0.95, 0.95, 0.98), Basis(Vector3.BACK, PI * 0.5))
	kit.shape(&"cylinder", Vector3(5.6, 0, 0), Vector3(5.3, 0.6, 5.3), Color(0.98, 0.42, 0.36), Basis(Vector3.BACK, PI * 0.5))
	kit.shape(&"cylinder", Vector3(-5.6, 0, 0), Vector3(5.3, 0.6, 5.3), Color(0.98, 0.42, 0.36), Basis(Vector3.BACK, PI * 0.5))
	for fin: int in 4:
		kit.solid(Vector3(-8.3, 1.9, 0), Vector3(2.4, 2.4, 0.2), Color(0.98, 0.42, 0.36), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * fin), Vector3.ZERO))
	kit.solid(Vector3(0.5, -3.7, 0), Vector3(3.6, 1.1, 1.5), DARK)
	for side: int in 2:
		var frame: Transform3D = Transform3D(Basis(Vector3.UP, PI * side), Vector3.ZERO)
		kit.neon(Vector3(0.5 if side == 0 else -0.5, -3.6, 0.77), Vector3(3.2, 0.4, 0.04), Color(1.0, 0.9, 0.6), frame)
		kit.solid(Vector3(0, 0, 3.24), Vector3(10.0, 2.6, 0.08), Color(0.1, 0.08, 0.2), frame)
		kit.text("AGI ATTEINTE*\n*à confirmer jeudi", Vector3(0, 0, 3.3), 1.1, Color(1.0, 0.9, 0.35), 9.2, frame)


## Pigeon du décor, `height` mètres de haut, pattes à l'origine.
static func _bird(props: PropCatalog, height: float) -> Node3D:
	var def: PropDef = props.find(&"pigeon") if props != null else null
	if def == null:
		return null
	var bird: Node3D = PropBuilder.build(def, Color(0, 0, 0, 0), false)
	var box: AABB = def.bounds()
	bird.name = "Bird"
	bird.scale = Vector3.ONE * height / maxf(box.size.y, 0.05)
	bird.position.y = -box.position.y * bird.scale.y
	TowerCrown.see_from_afar(bird)
	return bird


static func _paint(node: Node, material: Material) -> void:
	var instance: MeshInstance3D = node as MeshInstance3D
	if instance != null:
		instance.material_override = material
	for child: Node in node.get_children():
		_paint(child, material)
