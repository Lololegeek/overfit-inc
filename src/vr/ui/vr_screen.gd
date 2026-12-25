class_name VrScreen
extends Node3D
## Un écran flottant : montre tout ou partie d'un écran virtuel et lui renvoie
## les doigts et les rayons comme des clics de souris. Plusieurs écrans peuvent
## montrer des morceaux différents de la même image (la liste de l'établi, une
## notification, l'écran entier du PC).

## Le doigt appuie en traversant l'écran, et relâche en ressortant un peu plus.
const PRESS_DEPTH: float = 0.004
const RELEASE_DEPTH: float = 0.022
const TOUCH_RANGE: float = 0.09
## Glissement (pixels) au-delà duquel on fait défiler au lieu de cliquer.
const SCROLL_SLOP: float = 22.0
const WHEEL_STEP: float = 46.0

const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D screen : source_color, filter_linear;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float opacity = 1.0;
// Plaque sombre derrière les morceaux qui n'ont pas leur propre fond.
uniform float backing = 0.0;
// Pixels plus opaques que ce seuil : affichés par le casque lui-même.
uniform float cut = 2.0;
void fragment() {
	// Quatre lectures par pixel : vu de loin, un texte fin ne scintille plus.
	vec2 at = region.xy + UV * region.zw;
	vec2 across = dFdx(at);
	vec2 down = dFdy(at);
	vec4 seen = (texture(screen, at + across * 0.125 + down * 0.375)
			+ texture(screen, at - across * 0.125 - down * 0.375)
			+ texture(screen, at + across * 0.375 - down * 0.125)
			+ texture(screen, at - across * 0.375 + down * 0.125)) * 0.25;
	if (seen.a >= cut) {
		discard;
	}
	vec3 plate = vec3(0.03, 0.025, 0.07);
	float solid = max(seen.a, backing);
	ALBEDO = mix(plate, seen.rgb, solid > 0.0 ? clamp(seen.a / solid, 0.0, 1.0) : 0.0);
	ALPHA = solid * opacity;
}
"""

## Trou dans l'image du jeu (opacité zéro, profondeur écrite) : l'écran que le
## casque affiche derrière apparaît, et ce qui est devant le cache normalement.
const HOLE_SHADER: String = """
shader_type spatial;
render_mode unshaded, shadow_to_opacity, depth_draw_always, cull_disabled, shadows_disabled;
uniform sampler2D screen : filter_linear;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float cut = 0.6;
void fragment() {
	if (texture(screen, region.xy + UV * region.zw).a < cut) {
		discard;
	}
	ALBEDO = vec3(0.0);
}
"""

static var _shader: Shader = null
static var _hole_shader: Shader = null

var viewport: SubViewport
## Morceau montré, en pixels de l'interface.
var region: Rect2
## Mètres par pixel de l'interface.
var pixel_size: float = 0.001
var _mesh: MeshInstance3D = MeshInstance3D.new()
var _material: ShaderMaterial = ShaderMaterial.new()
var _hole: MeshInstance3D = null
var _opacity: float = 1.0
var _pressed: bool = false
var _pressed_at: Vector2 = Vector2.ZERO
var _last: Vector2 = Vector2.ZERO
var _scrolling: bool = false
var _scroll_left: float = 0.0


static func create(source: SubViewport, shown: Rect2, meters_per_pixel: float) -> VrScreen:
	var screen: VrScreen = VrScreen.new()
	screen.name = "Screen"
	screen.viewport = source
	screen.pixel_size = meters_per_pixel
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	screen._material.shader = _shader
	screen._material.set_shader_parameter(&"screen", source.get_texture())
	screen._mesh.mesh = QuadMesh.new()
	screen._mesh.material_override = screen._material
	screen._mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.add_child(screen._mesh)
	screen.show_region(shown)
	return screen


func show_region(shown: Rect2) -> void:
	if shown == region or shown.size.x < 1.0 or shown.size.y < 1.0:
		return
	region = shown
	(_mesh.mesh as QuadMesh).size = size()
	var full: Vector2 = canvas_size(viewport)
	var part: Vector4 = Vector4(shown.position.x / full.x, shown.position.y / full.y,
			shown.size.x / full.x, shown.size.y / full.y)
	_material.set_shader_parameter(&"region", part)
	if _hole != null:
		(_hole.material_override as ShaderMaterial).set_shader_parameter(&"region", part)


## Découpe les parties opaques de l'écran : le casque les affiche derrière.
func set_cut_out(value: bool, solid: float = 1.0) -> void:
	if value and _hole == null:
		_hole = _make_hole(solid)
	if _hole == null or _hole.visible == value:
		return
	_hole.visible = value
	_material.set_shader_parameter(&"cut", solid if value else 2.0)


func is_cut_out() -> bool:
	return _hole != null and _hole.visible


## Faux pendant une apparition ou une disparition en fondu.
func is_solid() -> bool:
	return _opacity > 0.99


func _make_hole(solid: float) -> MeshInstance3D:
	if _hole_shader == null:
		_hole_shader = Shader.new()
		_hole_shader.code = HOLE_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _hole_shader
	material.set_shader_parameter(&"screen", viewport.get_texture())
	material.set_shader_parameter(&"region", _material.get_shader_parameter(&"region"))
	material.set_shader_parameter(&"cut", solid)
	var hole: MeshInstance3D = MeshInstance3D.new()
	hole.name = "Hole"
	hole.mesh = _mesh.mesh
	hole.material_override = material
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hole.visible = false
	add_child(hole)
	return hole


func set_opacity(value: float) -> void:
	_opacity = value
	_material.set_shader_parameter(&"opacity", value)


func set_backing(value: float) -> void:
	_material.set_shader_parameter(&"backing", value)


## Passe devant le décor : un écran ne disparaît pas dans un mur.
func set_priority(value: int) -> void:
	_material.render_priority = value


func size() -> Vector2:
	return region.size * pixel_size


## Taille de l'interface, en pixels d'interface (pas ceux de l'image rendue).
static func canvas_size(source: SubViewport) -> Vector2:
	return Vector2(source.size_2d_override) if source.size_2d_override != Vector2i.ZERO else Vector2(source.size)


## Pixel visé par une demi-droite, ou Vector2.INF. `reach` limite la portée.
func hit(from: Vector3, direction: Vector3, reach: float = 8.0) -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var normal: Vector3 = global_basis.z.normalized()
	var facing: float = direction.dot(normal)
	if facing > -0.05:
		return {}
	var distance: float = (global_position - from).dot(normal) / facing
	if distance < 0.0 or distance > reach:
		return {}
	var at: Vector3 = from + direction * distance
	var pixel: Vector2 = pixel_of(at)
	if not region.has_point(pixel):
		return {}
	return {"at": at, "pixel": pixel, "distance": distance}


## Profondeur du doigt : positive devant l'écran, négative une fois traversé.
## INF s'il n'est pas en face.
func finger_depth(finger: Vector3) -> float:
	if not is_visible_in_tree() or not region.has_point(pixel_of(finger)):
		return INF
	return (finger - global_position).dot(global_basis.z.normalized())


func pixel_of(at: Vector3) -> Vector2:
	var local: Vector3 = global_transform.affine_inverse() * at
	return region.position + region.size * 0.5 + Vector2(local.x, -local.y) / pixel_size


# --- Souris simulée -----------------------------------------------------------------

func is_pressed() -> bool:
	return _pressed


func hover(pixel: Vector2) -> void:
	var moved: Vector2 = pixel - _last
	if moved.length_squared() < 0.05 and not _pressed:
		return
	_last = pixel
	if _pressed and _scroll(moved, pixel):
		return
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = pixel
	motion.global_position = pixel
	motion.relative = moved
	motion.screen_relative = moved
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if _pressed else 0 as MouseButtonMask
	viewport.push_input(motion, true)


func press(pixel: Vector2) -> void:
	if _pressed:
		return
	hover(pixel)
	_pressed = true
	_pressed_at = pixel
	_scrolling = false
	_scroll_left = 0.0
	_click(pixel, true)


func release() -> void:
	if not _pressed:
		return
	_pressed = false
	if not _scrolling:
		_click(_last, false)
	_scrolling = false


## Le rayon quitte l'écran : plus rien n'est survolé.
func leave() -> void:
	release()
	hover(Vector2(-40, -40))


func wheel(pixel: Vector2, up: bool) -> void:
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		event.pressed = down
		event.factor = 1.0
		event.position = pixel
		event.global_position = pixel
		viewport.push_input(event, true)


func _click(pixel: Vector2, down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0 as MouseButtonMask
	event.position = pixel
	event.global_position = pixel
	viewport.push_input(event, true)


## Glisser verticalement sur une page la fait défiler, comme sur un téléphone.
## Vrai si le geste sert au défilement.
func _scroll(moved: Vector2, pixel: Vector2) -> bool:
	if not _scrolling:
		var travel: Vector2 = pixel - _pressed_at
		if absf(travel.y) < SCROLL_SLOP or absf(travel.y) < absf(travel.x) or not _over_page():
			return false
		_scrolling = true
		# On relâche loin de tout bouton : le défilement ne doit rien activer.
		_click(Vector2(-40, -40), false)
	_scroll_left += moved.y
	while absf(_scroll_left) >= WHEEL_STEP:
		wheel(_pressed_at, _scroll_left > 0.0)
		_scroll_left -= signf(_scroll_left) * WHEEL_STEP
	return true


## Le point de départ est-il dans une page qui défile (et pas sur un curseur) ?
func _over_page() -> bool:
	var control: Control = viewport.gui_get_hovered_control()
	while control != null:
		if control is Range or control is LineEdit:
			return false
		if control is ScrollContainer:
			return true
		control = control.get_parent() as Control
	return false
