class_name HudControlsHint
extends HBoxContainer
## Aide des commandes en bas à gauche, en touches dessinées. Elle s'efface
## seule après quelques secondes.

## Paires « touche, action ». Pas de Array[PackedStringArray] en constante :
## dans le build web, la conversion des tableaux littéraux corrompt la mémoire
## (textes illisibles puis plantage au lancement, cf. docs/DEPLOIEMENT_WEB.md).
const KEYS: Array[Array] = [
	["ZQSD", "se déplacer"],
	["Maj", "courir"],
	["E", "interagir"],
	["Espace", "pause du temps"],
	["1 2 3", "vitesse"],
	["Échap", "menu"],
]
const SHOW_SECONDS: float = 9.0


func _init() -> void:
	name = "Hint"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 14)
	for entry: Array in KEYS:
		var pair: HBoxContainer = HBoxContainer.new()
		pair.add_theme_constant_override("separation", 6)
		pair.add_child(UiKit.keycap(str(entry[0]), 12))
		var text: Label = UiKit.label(str(entry[1]), 13, UiKit.TEXT_MUTED)
		text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		pair.add_child(text)
		add_child(pair)


func _ready() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(SHOW_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, 1.0)
