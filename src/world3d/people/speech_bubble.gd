class_name SpeechBubble
extends Label3D
## Bulle de parole d'un personnage : le texte sur un fond sombre arrondi, face à
## la caméra et de taille fixe à l'écran, cachée derrière les murs et quand on
## est trop loin pour savoir qui parle (plus de phrase qui flotte en plein ciel).

const PADDING: Vector2 = Vector2(28.0, 16.0)
const BACKGROUND: Color = Color(0.06, 0.07, 0.1, 0.78)
## Au-delà, on ne lit plus la bulle (on ne verrait pas à qui elle appartient).
const VISIBLE_UP_TO: float = 16.0

var _bubble: MeshInstance3D


func _init() -> void:
	visibility_range_end = VISIBLE_UP_TO
	visibility_range_end_margin = 2.0
	visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	render_priority = 1
	_bubble = MeshInstance3D.new()
	_bubble.name = "Bubble"
	_bubble.mesh = QuadMesh.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = BACKGROUND
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.fixed_size = true
	material.render_priority = 0
	_bubble.material_override = material
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble.visibility_range_end = VISIBLE_UP_TO
	_bubble.visibility_range_end_margin = 2.0
	_bubble.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(_bubble, false, Node.INTERNAL_MODE_FRONT)


## Change la phrase (vide : la bulle disparaît).
func say(line: String) -> void:
	text = line
	_bubble.visible = not line.is_empty()
	if line.is_empty():
		return
	var measured: Vector2 = font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
	(_bubble.mesh as QuadMesh).size = (measured + PADDING * 2.0) * pixel_size


func bubble_size() -> Vector2:
	return (_bubble.mesh as QuadMesh).size if _bubble.visible else Vector2.ZERO
