class_name DesktopWallpaper
extends Control
## Fond d'écran d'Overfit OS : dégradé sombre, logo en filigrane et devise.

const TOP_COLOR: Color = Color(0.07, 0.09, 0.16)
const BOTTOM_COLOR: Color = Color(0.13, 0.07, 0.17)
const MOTTOS: PackedStringArray = [
	"Votre GPU chauffe, donc vous existez.",
	"Overfit OS : entraîné sur vos espoirs, validé sur rien.",
	"Ici, chaque watt est une ligne de code.",
]


func _init() -> void:
	name = "Wallpaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, TOP_COLOR)
	gradient.set_color(1, BOTTOM_COLOR)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.6, 1.0)
	var background: TextureRect = TextureRect.new()
	background.texture = texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var rows: VBoxContainer = OsStyle.column(6)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(rows)
	var logo: Label = OsStyle.label("Overfit OS", 96, Color(1, 1, 1, 0.07))
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(logo)
	var motto: Label = OsStyle.label(MOTTOS[randi() % MOTTOS.size()], OsStyle.SIZE_BODY, Color(1, 1, 1, 0.16))
	motto.name = "Motto"
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(motto)
