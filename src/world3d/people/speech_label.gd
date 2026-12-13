class_name SpeechLabel
extends RefCounted
## Bulle de texte au-dessus d'un personnage : toujours face à la caméra,
## taille fixe à l'écran (lisible de près comme en haut d'un immeuble).

const COLOR: Color = Color(1.0, 0.95, 0.75)
const PIXEL_SIZE: float = 0.0011
const FONT_SIZE: int = 40


static func make(height: float, text: String = "") -> Label3D:
	var label: Label3D = Label3D.new()
	label.name = "Line"
	label.font = SceneKit.SIGN_FONT
	label.font_size = FONT_SIZE
	label.fixed_size = true
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 10
	label.outline_modulate = Color(0, 0, 0, 0.9)
	label.modulate = COLOR
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0, height, 0)
	label.width = 900.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	return label
