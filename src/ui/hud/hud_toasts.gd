class_name HudToasts
extends VBoxContainer
## Pile de messages brefs en bas de l'écran : chaque carte arrive en glissant,
## reste un moment puis s'efface. Trois au plus à la fois.

const MAX_VISIBLE: int = 3
const STAY_SECONDS: float = 3.2

var _last_text: String = ""


func _init() -> void:
	name = "Toasts"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 8)


func push(text: String) -> void:
	_last_text = text
	while get_child_count() >= MAX_VISIBLE:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var card: PanelContainer = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = UiKit.glass(12, 12)
	box.border_width_left = 4
	box.border_color = _accent_for(text)
	card.add_theme_stylebox_override("panel", box)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label: Label = UiKit.label(text, 16, UiKit.TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(minf(640.0, 12.0 + 8.5 * text.length()), 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(label)
	add_child(card)
	if not is_inside_tree():
		return
	card.modulate.a = 0.0
	var tween: Tween = card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.2)
	tween.tween_interval(STAY_SECONDS)
	tween.tween_property(card, "modulate:a", 0.0, 0.5)
	tween.tween_callback(card.queue_free)


func last_text() -> String:
	return _last_text


## Couleur du liseré selon le ton du message.
static func _accent_for(text: String) -> Color:
	var lower: String = text.to_lower()
	if lower.contains("objectif") or lower.contains("palier") or lower.begins_with("+"):
		return UiKit.MINT
	if lower.contains("faillite") or lower.contains("panne") or lower.contains("raté") or lower.begins_with("-"):
		return UiKit.PINK
	if lower.contains("sandbox"):
		return UiKit.GOLD
	return UiKit.VIOLET
