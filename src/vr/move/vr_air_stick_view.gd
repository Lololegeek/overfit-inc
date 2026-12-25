class_name VrAirStickView
extends Node3D
## Le dessin du joystick invisible, tant qu'on pince : un anneau à plat autour
## du point de départ, et un trait jusqu'aux doigts. Il verdit quand on avance
## et passe à l'or quand on court.

const REST: Color = Color(0.72, 0.66, 1.0, 0.55)
const MOVING: Color = Color(0.35, 0.95, 0.75, 0.8)
const RUNNING: Color = Color(1.0, 0.8, 0.35, 0.9)
## L'aide écrite s'efface une fois le geste appris (secondes de mouvement).
const LEARNT: float = 4.0

var _ring: MeshInstance3D = MeshInstance3D.new()
var _core: MeshInstance3D = MeshInstance3D.new()
var _knob: MeshInstance3D = MeshInstance3D.new()
var _line: MeshInstance3D = MeshInstance3D.new()
var _label: Label3D = Label3D.new()
var _ink: StandardMaterial3D = StandardMaterial3D.new()
var _practice: float = 0.0


func _init() -> void:
	name = "AirStick"
	top_level = true
	visible = false
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.render_priority = 40
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = VrAirStick.FULL - 0.0015
	torus.outer_radius = VrAirStick.FULL + 0.0015
	torus.rings = 40
	torus.ring_segments = 6
	_ring.mesh = torus
	_core.mesh = _ball(0.004)
	_knob.mesh = _ball(0.009)
	var stem: CylinderMesh = CylinderMesh.new()
	stem.top_radius = 0.0018
	stem.bottom_radius = 0.0018
	stem.height = 1.0
	stem.radial_segments = 6
	stem.rings = 0
	_line.mesh = stem
	for part: MeshInstance3D in [_ring, _core, _knob, _line]:
		part.material_override = _ink
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	_label.font = UiKit.FONT_BOLD
	_label.font_size = 40
	_label.pixel_size = 0.0004
	_label.outline_size = 14
	_label.outline_modulate = Color(0.04, 0.03, 0.09, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 50
	_label.outline_render_priority = 49
	_label.position = Vector3(0.0, 0.085, 0.0)
	add_child(_label)


## `space` : le repère du casque dans le monde. `strength` : poussée, de 0 à 1.
func draw(stick: VrAirStick, space: Transform3D, strength: float, help: String, delta: float) -> void:
	visible = true
	global_transform = space * Transform3D(Basis.IDENTITY, stick.center)
	var gap: Vector3 = stick.offset()
	_knob.position = gap
	_line.visible = gap.length() > 0.012
	if _line.visible:
		var up: Vector3 = gap.normalized()
		_line.transform = Transform3D(Basis(up.cross(Vector3.UP), gap, Vector3.UP), gap * 0.5)
	_ink.albedo_color = RUNNING if stick.running else REST.lerp(MOVING, clampf(strength * 2.0, 0.0, 1.0))
	if strength > 0.0:
		_practice += delta
	_label.visible = _practice < LEARNT
	_label.text = help


func put_away() -> void:
	visible = false


func _ball(radius: float) -> SphereMesh:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	return ball
