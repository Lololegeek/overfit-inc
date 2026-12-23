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
	add_theme_constant_override("separation", 10)


func push(text: String) -> void:
	_last_text = text
	while get_child_count() >= MAX_VISIBLE:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var card: HudToastCard = HudToastCard.build(text)
	add_child(card)
	if not is_inside_tree():
		return
	# Arrivée : la carte grandit un peu en apparaissant, puis la barre de
	# temps se vide avant le départ en fondu.
	card.modulate.a = 0.0
	card.pivot_offset = Vector2(card.get_combined_minimum_size().x * 0.5, 30)
	card.scale = Vector2(0.92, 0.92)
	var tween: Tween = card.create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "modulate:a", 1.0, 0.18)
	tween.tween_property(card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_method(card.set_remaining, 1.0, 0.0, STAY_SECONDS)
	tween.chain().tween_property(card, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(card.queue_free)


func last_text() -> String:
	return _last_text
