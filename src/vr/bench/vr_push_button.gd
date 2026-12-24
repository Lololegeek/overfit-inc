class_name VrPushButton
extends Node3D
## Un vrai gros bouton : on l'enfonce de l'index ou de la paume.

signal pressed

const TRAVEL: float = 0.012
const HEIGHT: float = 0.026

var radius: float = 0.032
var enabled: bool = true
var _cap: MeshInstance3D = MeshInstance3D.new()
var _paint: StandardMaterial3D = StandardMaterial3D.new()
var _label: Label3D = Label3D.new()
var _color: Color
var _down: float = 0.0
var _armed: bool = true


static func create(text: String, color: Color, size: float = 0.032) -> VrPushButton:
	var button: VrPushButton = VrPushButton.new()
	button.name = "Button"
	button.radius = size
	button._color = color
	var base: MeshInstance3D = MeshInstance3D.new()
	base.mesh = _disc(size * 1.35, size * 1.25, 0.014)
	base.position.y = 0.007
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.1)
	dark.roughness = 0.5
	base.material_override = dark
	button.add_child(base)
	button._cap.mesh = _disc(size, size * 0.92, HEIGHT)
	button._paint.roughness = 0.3
	button._paint.emission_enabled = true
	button._cap.material_override = button._paint
	button.add_child(button._cap)
	button._label.text = text
	button._label.font = UiKit.FONT_BOLD
	button._label.font_size = 32
	button._label.outline_size = 10
	button._label.pixel_size = 0.0006
	button._label.position = Vector3(0, 0.004, size * 1.35 + 0.014)
	button._label.rotation_degrees.x = -50.0
	button.add_child(button._label)
	return button


## Étiquette à plat sur le support, pour un bouton posé sur une paroi.
func lay_label() -> void:
	_label.rotation_degrees.x = -90.0
	_label.position.y = 0.003


## Suit le doigt le plus enfoncé. Renvoie vrai au moment du déclic.
func push(fingers: Array[Vector3]) -> bool:
	var down: float = 0.0
	if enabled and is_visible_in_tree():
		for finger: Vector3 in fingers:
			var local: Vector3 = global_transform.affine_inverse() * finger
			if Vector2(local.x, local.z).length() < radius * 1.15 and local.y > -0.03:
				down = maxf(down, clampf((HEIGHT + 0.016 - local.y) / TRAVEL, 0.0, 1.0))
	_down = down
	_cap.position.y = HEIGHT * 0.5 + 0.008 - _down * TRAVEL
	_paint.albedo_color = _color if enabled else _color.lerp(Color(0.25, 0.25, 0.28), 0.75)
	_paint.emission = _color
	_paint.emission_energy_multiplier = (0.35 + _down * 0.8) if enabled else 0.0
	if _down < 0.35:
		_armed = true
	elif _down > 0.9 and _armed:
		_armed = false
		pressed.emit()
		return true
	return false


static func _disc(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 28
	mesh.rings = 0
	return mesh
