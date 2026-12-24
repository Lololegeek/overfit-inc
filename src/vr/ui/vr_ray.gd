class_name VrRay
extends Node3D
## Le faisceau d'une main qui vise : un trait fin, un point au bout, et le nom
## de ce que l'on vise.

const IDLE: Color = Color(0.75, 0.7, 1.0, 0.45)
const HOT: Color = Color(0.35, 0.95, 1.0, 0.95)

var _line: MeshInstance3D = MeshInstance3D.new()
var _dot: MeshInstance3D = MeshInstance3D.new()
var _label: Label3D = Label3D.new()
var _ink: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	name = "Ray"
	top_level = true
	visible = false
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.render_priority = 40
	var beam: CylinderMesh = CylinderMesh.new()
	beam.top_radius = 0.0012
	beam.bottom_radius = 0.0022
	beam.height = 1.0
	beam.radial_segments = 6
	beam.rings = 0
	_line.mesh = beam
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.006
	ball.height = 0.012
	ball.radial_segments = 12
	ball.rings = 6
	_dot.mesh = ball
	for part: MeshInstance3D in [_line, _dot]:
		part.material_override = _ink
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	_label.font = UiKit.FONT_BOLD
	_label.font_size = 40
	_label.pixel_size = 0.0009
	_label.outline_size = 14
	_label.outline_modulate = Color(0.04, 0.03, 0.09, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 50
	_label.outline_render_priority = 49
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_label)


func aim(from: Vector3, to: Vector3, hot: bool, text: String = "") -> void:
	visible = true
	var along: Vector3 = to - from
	var length: float = maxf(along.length(), 0.001)
	var up: Vector3 = along / length
	var side: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	_line.global_transform = Transform3D(Basis(side, up * length, side.cross(up)), from + along * 0.5)
	_line.visible = length > 0.12
	_dot.global_position = to
	_dot.scale = Vector3.ONE * clampf(length, 0.5, 2.5)
	_ink.albedo_color = HOT if hot else IDLE
	_label.visible = not text.is_empty()
	if _label.visible:
		_label.text = text
		_label.global_position = to + Vector3.UP * 0.05
		_label.pixel_size = 0.0009 * clampf(length, 0.8, 3.0)


func put_away() -> void:
	visible = false


func text() -> String:
	return _label.text if visible and _label.visible else ""
