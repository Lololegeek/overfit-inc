class_name BenchHud
extends CanvasLayer
## Affichage de l'établi : la liste des étapes, le conseil du moment, la fiche
## de la pièce visée et les gros boutons (allumer, livrer, renvoyer, quitter).

signal power_pressed
signal deliver_pressed
signal cancel_pressed
signal next_pressed
signal leave_pressed
signal remove_pressed(mount_id: StringName)

const LAYER: int = 28
const SIDE_WIDTH: float = 300.0
const MESSAGE_SECONDS: float = 6.0
const SCREWS_LINE: String = "Glissez une pièce vers son fantôme · maintenez le clic sur les vis · glissez dans le vide pour tourner · molette : zoom · clic droit : démonter"
const TOUCH_LINE: String = "Glissez une pièce vers son fantôme · restez appuyé sur les vis · glissez dans le vide pour tourner · pincez pour zoomer"

var _root: Control
var _title: Label
var _bar: ProgressBar
var _steps: VBoxContainer
var _hint: Label
var _message_panel: PanelContainer
var _message: Label
var _message_left: float = 0.0
var _card: PanelContainer
var _card_name: Label
var _card_note: Label
var _card_remove: Button
var _card_mount: StringName = &""
var _power: Button
var _deliver: Button
var _next: Button
var _cancel: Button
var _cancel_armed: bool = false
var _ring: BenchRing


func _init() -> void:
	name = "BenchHud"
	layer = LAYER
	visible = false


func _ready() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_steps()
	_build_card()
	_build_footer()
	_build_message()
	_ring = BenchRing.new()
	_root.add_child(_ring)


func open() -> void:
	visible = true
	_cancel_armed = false
	_message_panel.visible = false
	show_part(null, null)


func close() -> void:
	visible = false


func refresh(order: WorkOrder, waiting: int) -> void:
	_title.text = order.title
	_bar.value = order.progress()
	_fill_steps(order)
	_power.visible = not order.tested
	_power.disabled = not order.can_test()
	_deliver.visible = order.tested
	_deliver.disabled = not order.can_deliver()
	_next.visible = waiting > 1
	_next.text = "Montage suivant (%d)" % (waiting - 1)
	_cancel.text = "Vraiment ?" if _cancel_armed else "Renvoyer les pièces"
	_hint.text = hint_for(order)


## Ce qu'il faut faire maintenant, en une phrase.
static func hint_for(order: WorkOrder) -> String:
	if order.can_deliver():
		return "Terminé. Appuyez sur « Livrer » avant que quelqu'un ne remarque les vis en trop."
	var step: MountDef = order.next_mount()
	if order.can_test() and (step == null or step.forgettable):
		var warning: String = " Vous avez bien regardé partout ?" if step != null else ""
		return "Tout l'essentiel est en place : appuyez sur « Allumer ».%s" % warning
	if step == null:
		return "Il manque quelque chose. Personne ne sait quoi."
	if order.is_placed(step.id):
		var left: int = 0
		for i: int in step.points.size():
			if not order.point_done(step.id, i):
				left += 1
		return "%s : %s.%s" % [step.verb, step.label, " Encore %d." % left if left > 1 else ""]
	return "%s. %s" % [step.label, step.hint]


## Fiche de la pièce visée ou tenue.
func show_part(order: WorkOrder, part: AssemblyPart) -> void:
	_card.visible = part != null
	if part == null:
		_card_mount = &""
		return
	var mount: MountDef = order.mount(part.mount_id)
	_card_mount = mount.id
	_card_name.text = order.name_of(mount)
	_card_note.text = order.note_of(mount)
	_card_remove.visible = part.placed


func say(text: String, bad: bool = false) -> void:
	if text.is_empty():
		return
	_message.text = text
	_message.add_theme_color_override("font_color", UiKit.GOLD if bad else UiKit.TEXT)
	_message_panel.visible = true
	_message_left = MESSAGE_SECONDS


## Dans le casque, allumer et livrer sont de vrais boutons, et on quitte
## l'établi en s'éloignant.
func use_headset_layout() -> void:
	for button: Button in [_power, _deliver, _root.find_child("Leave", true, false) as Button]:
		button.modulate.a = 0.0
		button.get_parent().move_child(button, -1)
	_hint.custom_minimum_size.x = 520.0


## Morceaux de l'affichage que la VR accroche séparément autour de l'établi.
func steps_rect() -> Rect2:
	return (_root.get_node("Steps") as Control).get_global_rect()


func advice_rect() -> Rect2:
	return (_message_panel if _message_panel.visible else _hint.get_parent() as Control).get_global_rect()


func buttons_rect() -> Rect2:
	var shown: Rect2 = _cancel.get_global_rect()
	return (shown.merge(_next.get_global_rect()) if _next.visible else shown).grow(10.0)


func message_text() -> String:
	return _message.text if _message_panel.visible else ""


func set_work(at: Vector2, amount: float) -> void:
	_ring.show_progress(at, amount)


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message_panel.visible = false


# --- Construction ----------------------------------------------------------------

func _build_steps() -> void:
	var panel: PanelContainer = UiKit.glass_panel(16, 16)
	panel.name = "Steps"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	_root.add_child(panel)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	panel.add_child(rows)
	_title = UiKit.label("", 17, UiKit.TEXT, UiKit.FONT_BOLD)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = SIDE_WIDTH - 32.0
	rows.add_child(_title)
	_bar = UiKit.progress_bar(6, UiKit.MINT)
	_bar.max_value = 1.0
	rows.add_child(_bar)
	_steps = VBoxContainer.new()
	_steps.add_theme_constant_override("separation", 1)
	rows.add_child(_steps)


## Une ligne par sorte de pièce : « Barrette de RAM 2/4 ».
func _fill_steps(order: WorkOrder) -> void:
	for child: Node in _steps.get_children():
		_steps.remove_child(child)
		child.queue_free()
	var labels: Array[String] = []
	var total: Dictionary[String, int] = {}
	var made: Dictionary[String, int] = {}
	for mount: MountDef in order.mounts():
		if not total.has(mount.label):
			labels.append(mount.label)
			total[mount.label] = 0
			made[mount.label] = 0
		total[mount.label] += 1
		if order.is_done(mount.id):
			made[mount.label] += 1
	var step: MountDef = order.next_mount()
	for label: String in labels:
		var done: bool = made[label] == total[label]
		var current: bool = step != null and step.label == label
		var row: HBoxContainer = HBoxContainer.new()
		var color: Color = UiKit.TEXT_FAINT if done else (UiKit.CYAN if current else UiKit.TEXT_MUTED)
		var mark: Label = UiKit.label("✓" if done else ("›" if current else "·"), 13, UiKit.MINT if done else color, UiKit.FONT_BOLD)
		mark.custom_minimum_size.x = 14.0
		row.add_child(mark)
		var name_label: Label = UiKit.label(label, 13, color, UiKit.FONT_BOLD if current else null)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		row.add_child(name_label)
		if total[label] > 1:
			row.add_child(UiKit.label("%d/%d" % [made[label], total[label]], 13, color))
		_steps.add_child(row)


func _build_card() -> void:
	_card = UiKit.glass_panel(16, 16)
	_card.name = "PartCard"
	_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.offset_right = -18.0
	_card.offset_left = -18.0 - SIDE_WIDTH
	_card.offset_top = 104.0
	_card.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	_root.add_child(_card)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	_card.add_child(rows)
	_card_name = UiKit.label("", 16, UiKit.TEXT, UiKit.FONT_BOLD)
	_card_note = UiKit.label("", 13, UiKit.TEXT_MUTED)
	for label: Label in [_card_name, _card_note]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = SIDE_WIDTH - 32.0
		rows.add_child(label)
	_card_remove = UiKit.menu_button("Démonter", false, 36)
	_card_remove.name = "Remove"
	_card_remove.pressed.connect(func() -> void: remove_pressed.emit(_card_mount))
	rows.add_child(_card_remove)


func _build_footer() -> void:
	var footer: VBoxContainer = VBoxContainer.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 18)
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 10)
	_root.add_child(footer)
	var bubble: PanelContainer = UiKit.glass_panel(14, 12)
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(bubble)
	_hint = UiKit.label("", 17, UiKit.TEXT, UiKit.FONT_BOLD)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.x = 620.0
	bubble.add_child(_hint)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(row)
	_cancel = _button(row, "Cancel", "Renvoyer les pièces", false)
	_cancel.pressed.connect(_on_cancel)
	_next = _button(row, "Next", "Montage suivant", false)
	_next.pressed.connect(func() -> void: next_pressed.emit())
	_power = _button(row, "Power", "Allumer", true)
	_power.pressed.connect(func() -> void: power_pressed.emit())
	_deliver = _button(row, "Deliver", "Livrer", true)
	_deliver.pressed.connect(func() -> void: deliver_pressed.emit())
	_button(row, "Leave", "Poser les outils (Échap)", false).pressed.connect(func() -> void: leave_pressed.emit())
	var help: Label = UiKit.label(TOUCH_LINE if TouchInput.is_enabled() else SCREWS_LINE, 12, UiKit.TEXT_FAINT)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(help)


func _button(row: HBoxContainer, button_name: String, text: String, primary: bool) -> Button:
	var button: Button = UiKit.menu_button(text, primary, 44)
	button.name = button_name
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return button


## Deux clics pour renvoyer un montage : le premier demande confirmation.
func _on_cancel() -> void:
	if _cancel_armed:
		_cancel_armed = false
		cancel_pressed.emit()
	else:
		_cancel_armed = true
		_cancel.text = "Vraiment ?"
		say("Le fournisseur reprend les pièces, mais pas à plein tarif : il a vu l'état de l'établi.", true)


func _build_message() -> void:
	_message_panel = UiKit.glass_panel(14, 14)
	_message_panel.name = "Message"
	_message_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_panel.offset_top = 18.0
	_message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_message_panel)
	_message = UiKit.label("", 16)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size.x = 480.0
	_message_panel.add_child(_message)
	_message_panel.visible = false
