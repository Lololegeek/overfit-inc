class_name OfficeBuilder
extends RefCounted
## Aménage un lieu dans son gros œuvre (OfficeShell) : une ou deux lampes, le
## coin PC (bureau, écrans, chaise, point de vue assis), la porte de sortie, les
## panneaux encadrés et tous les décors du lieu.

const WALL: float = OfficeShell.WALL
const MAIN_LIGHT: float = 1.2
const BOUNCE_LIGHT: float = 0.7
const SEAT_OFFSET: Vector3 = Vector3(-0.05, 1.22, 0.65)
const SEAT_PITCH: float = -0.15
const SITE_META: StringName = &"site_id"
const LEAVE_ACTION: StringName = &"leave_office"
const COMPUTER_ACTION: StringName = &"use_computer"


static func build(office: OfficeDef, site_name: String, props: PropCatalog) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Office_%s" % office.site_id
	OfficeShell.build(root, office)
	_lights(root, office, props)
	_computer_corner(root, office, props)
	_door(root, office, props)
	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	SceneKit.place_all(decor, office.placements, props)
	decor.add_child(_name_plate(office, site_name), true)
	for sign_def: SignDef in office.signs:
		SignBoard.hang(decor, sign_def)
	var talks: Node3D = Node3D.new()
	talks.name = "Talks"
	root.add_child(talks)
	SceneKit.add_talks(talks, office.talks)
	return root


## Plaque du lieu, à hauteur d'yeux à côté de la porte.
static func _name_plate(office: OfficeDef, site_name: String) -> Node3D:
	var plate: Node3D = Node3D.new()
	plate.name = "NamePlate"
	var title: SignDef = SignDef.new()
	title.text = site_name
	title.font_size = 34
	title.color = Color(1.0, 0.95, 0.78)
	title.rotation_y = 180.0
	var reach: float = SignBoard.fit(title).x * 0.5 + 1.0
	# Du côté de la porte où il reste le plus de mur.
	var side: float = -1.0 if office.door_x > 0.0 else 1.0
	title.position = Vector3(office.door_x + side * reach, 1.65, (office.size.z - WALL) * 0.5 - 0.03)
	SignBoard.hang(plate, title)
	return plate


static func _lights(root: Node3D, office: OfficeDef, props: PropCatalog) -> void:
	var lights: Node3D = Node3D.new()
	lights.name = "Lights"
	root.add_child(lights)
	var big: bool = office.size.x > 16.0
	for x: float in ([-office.size.x * 0.25, office.size.x * 0.25] if big else [0.0]):
		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(x, office.size.y - 0.4, 0.0)
		light.light_color = office.light_color
		light.light_energy = office.light_energy * MAIN_LIGHT
		light.omni_range = maxf(office.size.x * (0.6 if big else 1.0), office.size.z) * 1.1
		light.omni_attenuation = 0.6
		# Des ombres au sol, sinon les meubles flottent.
		light.shadow_enabled = true
		lights.add_child(light)
		# Clarté renvoyée par les murs, sans ombre : elle débouche les noirs.
		var bounce: OmniLight3D = OmniLight3D.new()
		bounce.position = Vector3(x, office.size.y * 0.45, 0.0)
		bounce.light_color = office.light_color.lerp(Color.WHITE, 0.4)
		bounce.light_energy = office.light_energy * BOUNCE_LIGHT
		bounce.light_specular = 0.0
		bounce.omni_range = light.omni_range
		bounce.omni_attenuation = 0.4
		lights.add_child(bounce)
	var lamp: PropDef = props.find(&"ceiling_lamp")
	if lamp == null:
		return
	var grid: Vector2i = OfficeShell.lamp_grid(office)
	var columns: int = grid.x
	var rows: int = grid.y
	var spots: Array[Transform3D] = []
	for column: int in columns:
		for row: int in rows:
			spots.append(Transform3D(Basis.IDENTITY, Vector3(
					-office.size.x * 0.5 + office.size.x / columns * (column + 0.5),
					office.size.y - 0.04, -office.size.z * 0.5 + office.size.z / rows * (row + 0.5))))
	lights.add_child(PropBuilder.build_row(lamp, Color(0, 0, 0, 0), spots, false), true)


static func _computer_corner(root: Node3D, office: OfficeDef, props: PropCatalog) -> void:
	var corner: Node3D = Node3D.new()
	corner.name = "Computer"
	corner.position = office.computer_position
	corner.rotation_degrees.y = office.computer_rotation
	root.add_child(corner)
	_add_prop(corner, props, &"desk", Vector3.ZERO)
	_add_prop(corner, props, &"monitor", Vector3(-0.38, 0.77, -0.15), 8.0)
	_add_prop(corner, props, &"monitor", Vector3(0.3, 0.77, -0.15), -8.0)
	_add_prop(corner, props, &"gaming_chair", Vector3(0.0, 0.0, 0.7), 180.0)
	var seat: Marker3D = Marker3D.new()
	seat.name = "Seat"
	seat.position = SEAT_OFFSET
	seat.rotation = Vector3(SEAT_PITCH, 0.0, 0.0)
	corner.add_child(seat)
	var area: Interactable = SceneKit.interactable(COMPUTER_ACTION, "S'asseoir au bureau",
			Vector3(0.0, 1.05, 0.0), Vector3(1.6, 0.6, 0.9))
	area.name = "Use"
	area.view_anchor = seat
	area.set_meta(SITE_META, office.site_id)
	corner.add_child(area)


static func _door(root: Node3D, office: OfficeDef, props: PropCatalog) -> void:
	var z: float = office.size.z * 0.5 - WALL * 0.5
	var door: Node3D = Node3D.new()
	door.name = "Door"
	door.position = Vector3(office.door_x, 0.0, z)
	root.add_child(door)
	SceneKit.block(door, Vector3(1.1, 2.15, 0.06), Vector3(0, 1.075, -0.12), Color(0.18, 0.16, 0.2), false)
	SceneKit.block(door, Vector3(0.9, 0.08, 0.05), Vector3(0, 2.3, -0.13), Color(0.2, 1.0, 0.45), false, 3.0)
	var exit_sign: SignDef = SignDef.new()
	exit_sign.text = "SORTIE · LA RUE"
	exit_sign.position = Vector3(0, 2.5, -0.16)
	exit_sign.rotation_y = 180.0
	exit_sign.font_size = 40
	exit_sign.color = Color(0.4, 1.0, 0.55)
	door.add_child(SceneKit.sign_label(exit_sign))
	var area: Interactable = SceneKit.interactable(LEAVE_ACTION, "Sortir dans la rue", Vector3(0, 1.05, -0.2),
			Vector3(1.0, 2.1, 0.3))
	area.name = "Leave"
	door.add_child(area)
	if props.find(&"plant") != null:
		_add_prop(root, props, &"plant", Vector3(office.door_x + 1.0, 0.0, z - 0.5))


static func _add_prop(parent: Node3D, props: PropCatalog, id: StringName, at: Vector3, yaw: float = 0.0) -> void:
	var prop: PropDef = props.find(id)
	if prop == null:
		return
	var node: Node3D = PropBuilder.build(prop)
	node.position = at
	node.rotation_degrees.y = yaw
	parent.add_child(node, true)
