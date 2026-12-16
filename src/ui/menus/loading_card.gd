class_name LoadingCard
extends CanvasLayer
## Carte « Chargement du garage… » affichée quand on a cliqué sur l'écran titre
## avant que le monde 3D ait fini de charger.

const LINES: PackedStringArray = [
	"On rebranche la RX 6600…",
	"On cherche le câble HDMI sous le lit de camp…",
	"Alibubba livre les meubles (il en manque un)…",
	"On souffle dans la cartouche du garage…",
]

var _label: Label
var _bar: ProgressBar


func _init() -> void:
	name = "LoadingCard"
	layer = 40
	visible = false
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.glass(20, 22))
	card.custom_minimum_size = Vector2(420, 0)
	center.add_child(card)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	card.add_child(rows)
	rows.add_child(UiKit.label("Chargement du garage", 20, UiKit.TEXT))
	_label = UiKit.label("", 14, UiKit.TEXT_MUTED)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_label)
	_bar = ProgressBar.new()
	_bar.name = "Progress"
	_bar.max_value = 100.0
	_bar.custom_minimum_size = Vector2(0, 18)
	rows.add_child(_bar)


func open(line_index: int) -> void:
	_label.text = LINES[posmod(line_index, LINES.size())]
	visible = true


func set_progress(fraction: float) -> void:
	_bar.value = clampf(fraction, 0.0, 1.0) * 100.0
