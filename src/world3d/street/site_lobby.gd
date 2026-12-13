class_name SiteLobby
extends RefCounted
## Hall d'entrée des locaux de la rue : on passe la porte ouverte, on traverse
## l'accueil, et franchir la porte du fond fait entrer dans les bureaux
## (WalkThrough, ou E sur la porte). Le reste du rez-de-chaussée est caché
## derrière la cloison du hall.

## Profondeur du hall depuis la façade.
const DEPTH: float = 3.6
const PARTITION: float = 0.2
const INNER_DOOR: Vector2 = Vector2(1.5, 2.3)
const INNER_DOOR_COLOR: Color = Color(0.32, 0.34, 0.38)
const LIGHT_COLOR: Color = Color(1.0, 0.93, 0.82)
const SIGN_COLOR: Color = Color(1.0, 0.85, 0.3)
const ENTER_PROMPT: String = "Entrer"
## Mobilier par défaut si street.json n'en donne pas : côté (-1 gauche,
## 1 droite), distance au mur de côté, distance à la cloison, orientation.
const DEFAULT_FURNITURE: Array[Dictionary] = [
	{"prop": &"potted_plant", "side": -1.0, "wall": 0.45, "z": 0.45, "rot": 0.0},
	{"prop": &"bench", "side": -1.0, "wall": 0.45, "z": 2.0, "rot": 90.0},
	{"prop": &"counter", "side": 1.0, "wall": 1.3, "z": 1.2, "rot": 0.0},
	{"prop": &"potted_plant", "side": 1.0, "wall": 0.45, "z": 0.45, "rot": 0.0},
]


static func build(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog,
		people: PeopleCatalog = null) -> void:
	var inner: Vector2 = InteriorShell.inner_size(building, layout)
	var depth: float = minf(DEPTH, inner.y - 0.5)
	var ceiling: float = layout.ground_ceiling()
	var lobby: Node3D = Node3D.new()
	lobby.name = "Interior"
	lobby.position = Vector3(0, 0, inner.y * 0.5 - depth * 0.5)
	root.add_child(lobby)
	var size: Vector2 = Vector2(inner.x, depth)
	var back: float = -depth * 0.5
	InteriorShell.line(lobby, size, ceiling, layout, building)
	_partition(lobby, inner.x, ceiling, back)
	if building.interior.is_empty():
		_default_furniture(lobby, props, inner.x, back)
	else:
		InteriorShell.furnish(lobby, building.interior, props, back)
	InteriorShell.populate(lobby, building.people, people, back)
	InteriorShell.place(lobby, props, &"ceiling_lamp", Vector3(0, ceiling - 0.05, 0), 0.0)
	InteriorShell.light(lobby, "LobbyLight", Vector3(0, ceiling - 0.4, 0), LIGHT_COLOR, 1.3,
			maxf(inner.x, depth) * 0.9)
	var door_at: Vector3 = lobby.position + Vector3(0, INNER_DOOR.y * 0.5, back + 0.45)
	var door: Interactable = SceneKit.interactable(BuildingBuilder.DOOR_ACTIONS[&"site"], ENTER_PROMPT, door_at,
			Vector3(INNER_DOOR.x, INNER_DOOR.y, 0.6))
	door.name = "Door"
	door.set_meta(BuildingBuilder.REF_META, building.ref)
	root.add_child(door)
	var threshold: WalkThrough = WalkThrough.create(BuildingBuilder.DOOR_ACTIONS[&"site"],
			lobby.position + Vector3(0, 1.0, back + 0.25), Vector3(INNER_DOOR.x - 0.2, 2.0, 0.3))
	threshold.name = "Threshold"
	threshold.set_meta(BuildingBuilder.REF_META, building.ref)
	root.add_child(threshold)


## Cloison du fond, solide, avec la porte des bureaux et son panneau.
static func _partition(lobby: Node3D, width: float, ceiling: float, back: float) -> void:
	SceneKit.block(lobby, Vector3(width, ceiling, PARTITION), Vector3(0, ceiling * 0.5, back - PARTITION * 0.5),
			Color(0.5, 0.5, 0.5), true).visible = false
	SceneKit.block(lobby, Vector3(INNER_DOOR.x, INNER_DOOR.y, 0.05),
			Vector3(0, INNER_DOOR.y * 0.5, back + 0.04), INNER_DOOR_COLOR, false, 0.0)
	SceneKit.block(lobby, Vector3(0.03, INNER_DOOR.y - 0.1, 0.06), Vector3(0, INNER_DOOR.y * 0.5, back + 0.07),
			INNER_DOOR_COLOR.darkened(0.5), false)
	var sign_def: SignDef = SignDef.new()
	sign_def.text = "BUREAUX"
	sign_def.position = Vector3(0, INNER_DOOR.y + 0.25, back + 0.05)
	sign_def.font_size = 40
	sign_def.color = SIGN_COLOR
	var label: Label3D = SceneKit.sign_label(sign_def)
	label.name = "OfficeSign"
	lobby.add_child(label)


static func _default_furniture(lobby: Node3D, props: PropCatalog, width: float, back: float) -> void:
	for item: Dictionary in DEFAULT_FURNITURE:
		var x: float = float(item["side"]) * (width * 0.5 - float(item["wall"]))
		InteriorShell.place(lobby, props, item["prop"], Vector3(x, 0, back + float(item["z"])), item["rot"])
