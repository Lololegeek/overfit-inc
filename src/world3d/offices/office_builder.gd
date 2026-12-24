class_name OfficeBuilder
extends RefCounted
## Construit l'intérieur d'un lieu : sol, murs, plafond et leurs collisions,
## fenêtres lumineuses, une ou deux lampes, le coin PC (bureau, écrans, chaise,
## point de vue assis), la porte de sortie et tous les décors du lieu.

const WALL: float = 0.2
const WINDOW_SPACING: float = 3.5
const LAMP_SPACING: float = 4.0
const SEAT_OFFSET: Vector3 = Vector3(-0.05, 1.22, 0.65)
const SEAT_PITCH: float = -0.15
const SITE_META: StringName = &"site_id"
const LEAVE_ACTION: StringName = &"leave_office"
const COMPUTER_ACTION: StringName = &"use_computer"


static func build(office: OfficeDef, site_name: String, props: PropCatalog) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Office_%s" % office.site_id
	_shell(root, office)
	_windows(root, office)
	_lights(root, office, props)
	_computer_corner(root, office, props)
	_door(root, office, props)
	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	SceneKit.place_all(decor, office.placements, props)
	var title: SignDef = SignDef.new()
	title.text = site_name
	title.position = Vector3(0.0, office.size.y - 0.6, -office.size.z * 0.5 + WALL * 0.5 + 0.02)
	title.font_size = 96
	# Crème sur les murs sombres, encre sur les murs clairs (datacenter, siège) :
	# sinon le nom du lieu ne se lit pas.
	title.color = Color(1.0, 0.95, 0.75) if office.wall_color.get_luminance() < 0.6 else Color(0.1, 0.13, 0.22)
	decor.add_child(SceneKit.sign_label(title), true)
	SceneKit.add_signs(decor, office.signs)
	var talks: Node3D = Node3D.new()
	talks.name = "Talks"
	root.add_child(talks)
	SceneKit.add_talks(talks, office.talks)
	return root


static func _shell(root: Node3D, office: OfficeDef) -> void:
	var shell: Node3D = Node3D.new()
	shell.name = "Shell"
	root.add_child(shell)
	var half: Vector3 = office.size * 0.5
	SceneKit.block(shell, Vector3(office.size.x, 0.1, office.size.z), Vector3(0, -0.05, 0), office.floor_color)
	SceneKit.block(shell, Vector3(office.size.x, 0.1, office.size.z), Vector3(0, office.size.y + 0.05, 0),
			office.ceiling_color)
	SceneKit.block(shell, Vector3(office.size.x, office.size.y, WALL), Vector3(0, half.y, -half.z), office.wall_color)
	SceneKit.block(shell, Vector3(office.size.x, office.size.y, WALL), Vector3(0, half.y, half.z), office.wall_color)
	SceneKit.block(shell, Vector3(WALL, office.size.y, office.size.z), Vector3(-half.x, half.y, 0), office.wall_color)
	SceneKit.block(shell, Vector3(WALL, office.size.y, office.size.z), Vector3(half.x, half.y, 0), office.wall_color)
	# Plinthe sombre : elle détache les murs du sol sans ombres.
	var trim: Color = office.wall_color.darkened(0.45)
	SceneKit.block(shell, Vector3(office.size.x, 0.12, WALL + 0.02), Vector3(0, 0.06, -half.z), trim, false)
	SceneKit.block(shell, Vector3(WALL + 0.02, 0.12, office.size.z), Vector3(-half.x, 0.06, 0), trim, false)
	SceneKit.block(shell, Vector3(WALL + 0.02, 0.12, office.size.z), Vector3(half.x, 0.06, 0), trim, false)


static func _windows(root: Node3D, office: OfficeDef) -> void:
	var windows: Node3D = Node3D.new()
	windows.name = "Windows"
	root.add_child(windows)
	var count: int = maxi(1, floori((office.size.z - 2.0) / WINDOW_SPACING))
	var height: float = minf(1.3, office.size.y - 1.3)
	for index: int in count:
		var z: float = -office.size.z * 0.5 + 1.5 + WINDOW_SPACING * (float(index) + 0.5)
		for side: float in [-1.0, 1.0]:
			var x: float = side * (office.size.x * 0.5 - WALL * 0.5 - 0.01)
			SceneKit.block(windows, Vector3(0.02, height, 1.8), Vector3(x, 0.9 + height * 0.5, z),
					office.window_color, false, 1.2)


static func _lights(root: Node3D, office: OfficeDef, props: PropCatalog) -> void:
	var lights: Node3D = Node3D.new()
	lights.name = "Lights"
	root.add_child(lights)
	var big: bool = office.size.x > 16.0
	for x: float in ([-office.size.x * 0.25, office.size.x * 0.25] if big else [0.0]):
		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(x, office.size.y - 0.4, 0.0)
		light.light_color = office.light_color
		light.light_energy = office.light_energy
		light.omni_range = maxf(office.size.x * (0.6 if big else 1.0), office.size.z) * 1.1
		light.omni_attenuation = 0.6
		light.shadow_enabled = false
		lights.add_child(light)
	var lamp: PropDef = props.find(&"ceiling_lamp")
	if lamp == null:
		return
	var columns: int = maxi(1, floori(office.size.x / LAMP_SPACING))
	var rows: int = maxi(1, floori(office.size.z / LAMP_SPACING))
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
