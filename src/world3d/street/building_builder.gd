class_name BuildingBuilder
extends RefCounted
## Construit un bâtiment de la rue : un volume plein, des bandeaux de fenêtres
## allumées (un par étage, pour rester léger), une porte qu'on peut viser,
## l'enseigne, et selon la sorte un auvent de boutique, une porte de garage ou
## un panneau « À vendre ».

const FLOOR_HEIGHT: float = 3.2
const REF_META: StringName = &"ref"
const DOOR_ACTIONS: Dictionary[StringName, StringName] = {
	&"garage": &"enter_garage",
	&"site": &"enter_site",
	&"shop": &"open_shop",
}
const WINDOW_COLOR: Color = Color(1.0, 0.86, 0.55)
const GLASS_COLOR: Color = Color(0.55, 0.8, 1.0)


static func build(building: BuildingDef) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Building_%s" % building.id
	root.position = building.position
	root.rotation_degrees.y = building.rotation_y
	var size: Vector3 = building.size
	SceneKit.block(root, size, Vector3(0, size.y * 0.5, 0), building.color)
	SceneKit.block(root, Vector3(size.x + 0.3, 0.3, size.z + 0.3), Vector3(0, size.y + 0.15, 0),
			building.color.darkened(0.35), false)
	_window_bands(root, building)
	var front: float = size.z * 0.5
	match building.kind:
		&"garage":
			_garage_door(root, building, front)
		&"shop":
			_shop_front(root, building, front)
		_:
			SceneKit.block(root, Vector3(1.4, 2.3, 0.1), Vector3(0, 1.15, front + 0.02), building.accent.darkened(0.5), false)
	if not building.sign_text.is_empty():
		var sign_def: SignDef = SignDef.new()
		sign_def.text = building.sign_text
		sign_def.position = Vector3(0, minf(size.y - 0.8, 4.2), front + 0.12)
		sign_def.font_size = 150 if building.kind != &"decor" else 110
		sign_def.color = building.accent.lightened(0.35)
		root.add_child(SceneKit.sign_label(sign_def), true)
	if building.kind == &"site":
		var status: SignDef = SignDef.new()
		status.text = ""
		status.position = Vector3(0, 2.75, front + 0.12)
		status.font_size = 80
		status.color = Color(1.0, 0.85, 0.3)
		var label: Label3D = SceneKit.sign_label(status)
		label.name = "Status"
		root.add_child(label)
	if DOOR_ACTIONS.has(building.kind):
		var door_width: float = 3.2 if building.kind == &"garage" else 1.6
		var area: Interactable = SceneKit.interactable(DOOR_ACTIONS[building.kind], "Entrer",
				Vector3(0, 1.2, front + 0.3), Vector3(door_width, 2.4, 0.6))
		area.name = "Door"
		area.set_meta(REF_META, building.ref)
		root.add_child(area)
	return root


static func _window_bands(root: Node3D, building: BuildingDef) -> void:
	var floors: int = floori(building.size.y / FLOOR_HEIGHT)
	var front: float = building.size.z * 0.5 + 0.03
	var first: int = 1 if building.kind != &"decor" else 0
	var glass: Color = GLASS_COLOR if building.ref == &"lake_datacenter" or building.ref == &"tower" else WINDOW_COLOR
	for level: int in range(first, floors):
		var y: float = FLOOR_HEIGHT * (float(level) + 0.55)
		SceneKit.block(root, Vector3(building.size.x - 1.2, 1.2, 0.05), Vector3(0, y, front), glass, false, 0.9)
		if building.size.x > 9.0:
			SceneKit.block(root, Vector3(0.05, 1.2, building.size.z - 1.2), Vector3(building.size.x * 0.5 + 0.03, y, 0),
					glass, false, 0.9)


static func _garage_door(root: Node3D, building: BuildingDef, front: float) -> void:
	SceneKit.block(root, Vector3(3.4, 2.6, 0.08), Vector3(0, 1.3, front + 0.04), Color(0.62, 0.64, 0.66), false)
	for index: int in 6:
		SceneKit.block(root, Vector3(3.4, 0.04, 0.1), Vector3(0, 0.25 + index * 0.42, front + 0.06),
				Color(0.45, 0.47, 0.5), false)
	SceneKit.block(root, Vector3(0.9, 0.06, 0.06), Vector3(0, 2.75, front + 0.1), building.accent, false, 3.0)


static func _shop_front(root: Node3D, building: BuildingDef, front: float) -> void:
	SceneKit.block(root, Vector3(building.size.x - 2.6, 1.6, 0.05), Vector3(-0.9, 1.4, front + 0.03),
			building.accent.lerp(Color.WHITE, 0.55), false, 0.7)
	SceneKit.block(root, Vector3(1.2, 2.2, 0.08), Vector3(building.size.x * 0.5 - 1.0, 1.1, front + 0.03),
			Color(0.15, 0.13, 0.12), false)
	var awning: MeshInstance3D = SceneKit.block(root, Vector3(building.size.x, 0.08, 1.6),
			Vector3(0, 2.75, front + 0.75), building.accent, false)
	awning.rotation_degrees.x = 14.0
