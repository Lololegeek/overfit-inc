class_name TowerSite
extends Node3D
## Le terrain du Gratte-Cloud, derrière la grille du square : la palissade et
## son panneau, puis la tour elle-même, étage par étage, et la grue pendant les
## travaux. Reconstruit seulement les étages qui ont changé.

## Centre du terrain dans le repère de la rue, entre la grille et les immeubles du fond.
const LOT: Vector3 = Vector3(5.0, 0.0, -36.5)
const PAD: Vector2 = Vector2(20.0, 18.0)
## Panneau de chantier, entre l'affiche ClosedMind et l'entrée.
const BOARD_X: float = -4.4
const WHEEL_SPEED: float = 0.18
## Devant la grille du square, là où l'on s'arrête pour regarder.
const VIEWPOINT: Vector3 = Vector3(5.0, 1.4, -24.0)

var _props: PropCatalog
var _tower: Node3D
var _floors: Array[Node3D] = []
var _signature: PackedStringArray = []
var _extras: Node3D = null
var _extras_signature: String = "?"
var _board: Label3D
var _talk: Interactable
var _wheels: Array[Node3D] = []


static func create(props: PropCatalog) -> TowerSite:
	var site: TowerSite = TowerSite.new()
	site.name = "GratteCloud"
	site.position = LOT
	site._props = props
	site._tower = Node3D.new()
	site._tower.name = "Tower"
	site.add_child(site._tower)
	site._ground()
	return site


## Fait correspondre la tour visible à celle de l'entreprise.
func sync(company: Company) -> void:
	var settings: TowerSettings = company.data.tower
	var tower: Tower = company.tower
	_board.text = board_text(settings, tower)
	_talk.set_meta(SceneKit.LINES_META, talk_lines(settings, tower))
	var wanted: PackedStringArray = []
	for index: int in tower.height():
		wanted.append("travaux" if index == tower.site_floor else String(tower.floors[index]))
	if wanted != _signature:
		_rebuild(settings, tower, wanted)
	var extras: String = "%d:%d:%s" % [tower.height(), tower.site_floor, tower.is_complete(settings)]
	if extras != _extras_signature:
		_extras_signature = extras
		_rebuild_extras(settings, tower)


func floor_count() -> int:
	return _floors.size()


func is_building() -> bool:
	return _extras != null and _extras.has_node("Crane")


static func board_text(settings: TowerSettings, tower: Tower) -> String:
	if tower.is_building():
		return "CHANTIER INTERDIT AU PUBLIC\nICI, BIENTÔT : %s\n(casque obligatoire, même pour les pigeons)" % settings.floors[tower.site_floor].find(tower.site_option).sign_text
	if tower.is_complete(settings):
		return "LE GRATTE-CLOUD\nSiège d'Overfit Inc.\nLe garage reste ouvert, Mamie y tient"
	if tower.height() == 0:
		return "TERRAIN À BÂTIR\nVue imprenable sur un kebab\nPermis de construire signé par un pigeon"
	return "LE GRATTE-CLOUD · %d ÉTAGE%s SUR %d\nLa suite dès que quelqu'un paie" % [tower.height(), "S" if tower.height() > 1 else "", settings.size()]


static func talk_lines(settings: TowerSettings, tower: Tower) -> PackedStringArray:
	if tower.is_building():
		return ["Trois ouvriers regardent un quatrième travailler. Le quatrième regarde un tuto.",
				"Le grutier te fait signe. Ou il chasse une guêpe. Dans le doute, tu salues.",
				"Panneau : « 0 jour sans accident ». Quelqu'un a barré le zéro et écrit « bientôt »."]
	if tower.height() == 0:
		return ["Un terrain vague, à vendre, avec vue sur le kebab. Tu sens déjà les étages.",
				"Un pigeon te tend un permis de construire. Il manque juste tout l'argent. Appli Gratte-Cloud, sur le PC."]
	if tower.is_complete(settings):
		return ["Huit étages. Tout ça a commencé avec une RX 6600 prêtée.", "Tu cherches l'ascenseur. Il est en phase d'apprentissage.",
				"Mamie a demandé un bureau au sommet. Elle a apporté ses rideaux."]
	return ["Ça monte. Les voisins disent « ça cache le soleil ». Les pigeons disent « rou ».",
			"Tu comptes les étages. Tu recomptes. C'est bien toi qui as payé tout ça."]


func _rebuild(settings: TowerSettings, tower: Tower, wanted: PackedStringArray) -> void:
	for index: int in maxi(wanted.size(), _floors.size()):
		if index < wanted.size() and index < _signature.size() and wanted[index] == _signature[index]:
			continue
		if index < _floors.size() and _floors[index] != null:
			_floors[index].queue_free()
		if index >= wanted.size():
			continue
		var option: TowerOptionDef = tower.option_at(settings, index)
		var node: Node3D = TowerFloorModel.build(option, index, _props) if option != null else TowerFloorModel.scaffold(index)
		node.position.y = TowerFloorModel.HEIGHT * index
		_tower.add_child(node, true)
		if index < _floors.size():
			_floors[index] = node
		else:
			_floors.append(node)
	_floors.resize(wanted.size())
	_signature = wanted
	_wheels.clear()
	for node: Node3D in _floors:
		var wheel: Node3D = node.get_node_or_null("FerrisWheel") as Node3D
		if wheel != null:
			_wheels.append(wheel)


## Étage en chantier au sommet, grue, ou toit provisoire.
func _rebuild_extras(settings: TowerSettings, tower: Tower) -> void:
	if _extras != null:
		_extras.queue_free()
	_extras = Node3D.new()
	_extras.name = "Extras"
	add_child(_extras)
	var top: int = tower.height()
	if tower.site_floor == top:
		var frame: Node3D = TowerFloorModel.scaffold(top)
		frame.position.y = TowerFloorModel.HEIGHT * top
		_extras.add_child(frame)
	elif top > 0 and top < settings.size():
		var roof: Node3D = TowerFloorModel.roof(top - 1)
		roof.position.y = TowerFloorModel.HEIGHT * top
		_extras.add_child(roof)
	if tower.is_building():
		var crane: TowerCrane = TowerCrane.create()
		var level: int = tower.site_floor
		# La grue se tient sur le toit, au coin du fond ; pour un étage à refaire, au pied.
		var half: float = TowerFloorModel.width(level) * 0.5
		crane.position = Vector3(half * 0.55, TowerFloorModel.HEIGHT * level + TowerFloorModel.SLAB, -half * 0.5) if level == top \
				else Vector3(-TowerFloorModel.BASE_WIDTH * 0.5 - 1.6, 0, 3.0)
		_extras.add_child(crane)


func _ground() -> void:
	var kit: TowerKit = TowerKit.create("Lot")
	kit.wall(&"concrete", Vector3(0, 0.05, 0), Vector3(PAD.x, 0.1, PAD.y), Color(0.8, 0.79, 0.76))
	# Palissade de planches sur les côtés et le fond ; devant, la grille du square suffit.
	var planks: int = 26
	for side: float in [-1.0, 1.0]:
		for plank: int in planks:
			var shade: float = fmod(plank * 0.37 + side, 1.0) * 0.12
			kit.solid(Vector3(side * PAD.x * 0.5, 1.0, (float(plank) / (planks - 1) - 0.5) * PAD.y), Vector3(0.08, 2.0, PAD.y / planks * 0.94),
					Color(0.2, 0.42, 0.34).lightened(shade))
	# Panneau de chantier sur deux poteaux, au-dessus de la grille.
	var front: float = PAD.y * 0.5 + 0.6
	for post: float in [-1.0, 1.0]:
		kit.solid(Vector3(BOARD_X + post * 2.4, 1.7, front), Vector3(0.16, 3.4, 0.16), Color(0.42, 0.36, 0.3))
	kit.solid(Vector3(BOARD_X, 2.7, front + 0.1), Vector3(5.8, 1.9, 0.1), Color(0.95, 0.78, 0.15))
	kit.solid(Vector3(BOARD_X, 2.7, front + 0.13), Vector3(5.5, 1.6, 0.1), Color(0.1, 0.12, 0.16))
	add_child(kit.finish())
	_board = Label3D.new()
	_board.name = "Board"
	_board.font = TowerKit.FONT
	_board.font_size = 48
	_board.pixel_size = 0.0052
	_board.outline_size = 0
	_board.modulate = Color(1.0, 0.95, 0.8)
	_board.position = Vector3(BOARD_X, 2.7, front + 0.2)
	add_child(_board)
	_talk = SceneKit.interactable(SceneKit.TALK_ACTION, "Regarder le Gratte-Cloud", VIEWPOINT - LOT, Vector3(8.0, 2.6, 1.6))
	_talk.name = "Look"
	add_child(_talk)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for wheel: Node3D in _wheels:
		wheel.rotation.x += delta * WHEEL_SPEED
