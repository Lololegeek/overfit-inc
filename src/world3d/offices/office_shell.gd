class_name OfficeShell
extends RefCounted
## Gros œuvre d'un lieu : sol, murs et plafond revêtus avec leurs collisions,
## plinthe, corniche, poutres, et fenêtres encadrées sur les murs de côté.

const WALL: float = 0.2
const SKIRTING: Vector2 = Vector2(0.03, 0.12)
const CORNICE: Vector2 = Vector2(0.06, 0.08)
const WAINSCOT_HEIGHT: float = 1.0
const WAINSCOT_DEPTH: float = 0.03
const RAIL: Vector2 = Vector2(0.05, 0.05)
const WINDOW_SPACING: float = 3.5
const WINDOW_WIDTH: float = 1.8
const WINDOW_SILL: float = 0.95
const FRAME: float = 0.07
const FRAME_DEPTH: float = 0.09
const FRAME_COLOR: Color = Color(0.93, 0.93, 0.91)

static var _paint: StandardMaterial3D


static func build(root: Node3D, office: OfficeDef) -> void:
	var shell: Node3D = Node3D.new()
	shell.name = "Shell"
	root.add_child(shell)
	var size: Vector3 = office.size
	var half: Vector3 = size * 0.5
	var style: OfficeStyle = office.style
	var wall: Color = OfficeStyle.tint(style.wall, office.wall_color)
	SceneKit.surface_block(shell, Vector3(size.x, 0.1, size.z), Vector3(0, -0.05, 0), style.ground,
			OfficeStyle.tint(style.ground, office.floor_color))
	var roof: MeshInstance3D = SceneKit.block(shell, Vector3(size.x, 0.1, size.z), Vector3(0, size.y + 0.05, 0),
			office.ceiling_color.darkened(0.1), true, InteriorShell.CEILING_GLOW)
	if not style.ceiling.is_empty():
		roof.material_override = SurfaceLibrary.material(style.ceiling, OfficeStyle.tint(style.ceiling, office.ceiling_color))
	SceneKit.surface_block(shell, Vector3(size.x, size.y, WALL), Vector3(0, half.y, -half.z), style.back,
			OfficeStyle.tint(style.back, office.wall_color))
	SceneKit.surface_block(shell, Vector3(size.x, size.y, WALL), Vector3(0, half.y, half.z), style.wall, wall)
	for side: float in [-1.0, 1.0]:
		SceneKit.surface_block(shell, Vector3(WALL, size.y, size.z), Vector3(side * half.x, half.y, 0), style.wall, wall)
	if not style.wainscot.is_empty():
		_wainscot(shell, office)
	var joinery: BoxBatch = BoxBatch.new()
	_trim(joinery, office)
	_beams(joinery, office)
	_windows(root, joinery, office)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Joinery"
	mesh.mesh = joinery.commit()
	mesh.material_override = _joinery_material()
	shell.add_child(mesh)


## Vrai si une affiche du mur de côté (`side` : -1 ou 1) passe devant un élément
## centré en `z`, large de `width` et qui monte jusqu'à `top`.
static func _covered(office: OfficeDef, side: float, z: float, width: float, top: float) -> bool:
	for sign_def: SignDef in office.signs:
		var on_side: bool = absf(sign_def.position.x) > office.size.x * 0.5 - 0.3 and signf(sign_def.position.x) == side
		if not on_side:
			continue
		var size: Vector2 = SignBoard.fit(sign_def)
		if absf(sign_def.position.z - z) < (size.x + width) * 0.5 and sign_def.position.y - size.y * 0.5 < top:
			return true
	return false


## Centre des fenêtres le long des murs de côté.
static func window_spots(office: OfficeDef) -> PackedFloat32Array:
	var spots: PackedFloat32Array = PackedFloat32Array()
	if office.style.view == WindowView.NONE:
		return spots
	var count: int = maxi(1, floori((office.size.z - 2.0) / WINDOW_SPACING))
	for index: int in count:
		spots.append(WINDOW_SPACING * (float(index) - float(count - 1) * 0.5))
	return spots


static func window_height(office: OfficeDef) -> float:
	return clampf(office.size.y - 1.9, 1.0, 2.0)


static func _wainscot(shell: Node3D, office: OfficeDef) -> void:
	var inner: Vector2 = Vector2(office.size.x, office.size.z) - Vector2.ONE * WALL
	var kind: StringName = office.style.wainscot
	var y: float = WAINSCOT_HEIGHT * 0.5
	for side: float in [-1.0, 1.0]:
		SceneKit.surface_block(shell, Vector3(inner.x, WAINSCOT_HEIGHT, WAINSCOT_DEPTH),
				Vector3(0, y, side * (inner.y - WAINSCOT_DEPTH) * 0.5), kind, Color.WHITE, false)
		SceneKit.surface_block(shell, Vector3(WAINSCOT_DEPTH, WAINSCOT_HEIGHT, inner.y),
				Vector3(side * (inner.x - WAINSCOT_DEPTH) * 0.5, y, 0), kind, Color.WHITE, false)


static func _trim(batch: BoxBatch, office: OfficeDef) -> void:
	var trim: Color = office.style.trim_color
	_band(batch, office, SKIRTING, SKIRTING.y * 0.5, trim, 0.0)
	_band(batch, office, CORNICE, office.size.y - CORNICE.y * 0.5, office.ceiling_color.darkened(0.12), 0.0)
	if not office.style.wainscot.is_empty():
		_band(batch, office, RAIL, WAINSCOT_HEIGHT + RAIL.y * 0.5, trim, 0.0)
		_band(batch, office, SKIRTING, SKIRTING.y * 0.5, trim, WAINSCOT_DEPTH)


## Bandeau qui fait le tour de la pièce à la hauteur `y`.
static func _band(batch: BoxBatch, office: OfficeDef, profile: Vector2, y: float, color: Color, inset: float) -> void:
	var inner: Vector2 = Vector2(office.size.x, office.size.z) - Vector2.ONE * (WALL + inset * 2.0)
	for side: float in [-1.0, 1.0]:
		_box(batch, Vector3(0, y, side * (inner.y - profile.x) * 0.5), Vector3(inner.x, profile.y, profile.x), color)
		_box(batch, Vector3(side * (inner.x - profile.x) * 0.5, y, 0), Vector3(profile.x, profile.y, inner.y), color)


## Poutres en travers, entre deux rangées de lampes, posées sur des poteaux
## plaqués aux murs.
static func _beams(batch: BoxBatch, office: OfficeDef) -> void:
	var beam: Vector2 = office.style.beams
	if beam == Vector2.ZERO:
		return
	var rows: int = lamp_grid(office).y
	var step: float = office.size.z / float(rows)
	for row: int in range(1, rows):
		var z: float = -office.size.z * 0.5 + step * float(row)
		_box(batch, Vector3(0, office.size.y - beam.y * 0.5, z), Vector3(office.size.x - WALL, beam.y, beam.x),
				office.style.beam_color)
		if window_at(office, z):
			continue
		for side: float in [-1.0, 1.0]:
			if _covered(office, side, z, beam.x, office.size.y):
				continue
			_box(batch, Vector3(side * (office.size.x - WALL - beam.x) * 0.5, office.size.y * 0.5, z),
					Vector3(beam.x, office.size.y, beam.x), office.style.beam_color)


## Vrai si une fenêtre se trouve à cet endroit des murs de côté.
static func window_at(office: OfficeDef, z: float) -> bool:
	for spot: float in window_spots(office):
		if absf(spot - z) < WINDOW_WIDTH * 0.5 + 0.3:
			return true
	return false


## Rangées de plafonniers : colonnes (x) et rangs (z).
static func lamp_grid(office: OfficeDef) -> Vector2i:
	const SPACING: float = 4.0
	return Vector2i(maxi(1, floori(office.size.x / SPACING)), maxi(1, floori(office.size.z / SPACING)))


static func _windows(root: Node3D, batch: BoxBatch, office: OfficeDef) -> void:
	var windows: Node3D = Node3D.new()
	windows.name = "Windows"
	root.add_child(windows)
	var height: float = window_height(office)
	var y: float = WINDOW_SILL + height * 0.5
	var face: float = (office.size.x - WALL) * 0.5
	for z: float in window_spots(office):
		for side: float in [-1.0, 1.0]:
			if _covered(office, side, z, WINDOW_WIDTH + FRAME * 2.0, WINDOW_SILL + height + FRAME):
				continue
			var pane: MeshInstance3D = MeshInstance3D.new()
			var quad: QuadMesh = QuadMesh.new()
			quad.size = Vector2(WINDOW_WIDTH, height)
			pane.mesh = quad
			pane.position = Vector3(side * (face - 0.012), y, z)
			pane.rotation.y = -side * PI * 0.5
			pane.material_override = WindowView.material(office.style.view)
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			windows.add_child(pane, true)
			_frame(batch, Vector3(side * (face - FRAME_DEPTH * 0.5), y, z), height, side)


static func _frame(batch: BoxBatch, center: Vector3, height: float, side: float) -> void:
	var tall: float = height + FRAME * 2.0
	for edge: float in [-1.0, 1.0]:
		_box(batch, center + Vector3(0, 0, edge * (WINDOW_WIDTH + FRAME) * 0.5), Vector3(FRAME_DEPTH, tall, FRAME), FRAME_COLOR)
		_box(batch, center + Vector3(0, edge * (height + FRAME) * 0.5, 0), Vector3(FRAME_DEPTH, FRAME, WINDOW_WIDTH), FRAME_COLOR)
	# Montant du milieu et appui de fenêtre.
	_box(batch, center + Vector3(side * 0.015, 0, 0), Vector3(0.05, height, 0.05), FRAME_COLOR)
	_box(batch, center + Vector3(-side * 0.05, -(height * 0.5 + FRAME + 0.015), 0),
			Vector3(FRAME_DEPTH + 0.1, 0.03, WINDOW_WIDTH + 0.3), FRAME_COLOR)


static func _box(batch: BoxBatch, at: Vector3, size: Vector3, color: Color) -> void:
	batch.add(Transform3D(Basis.IDENTITY, at), size, color)


static func _joinery_material() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.6
	return _paint
