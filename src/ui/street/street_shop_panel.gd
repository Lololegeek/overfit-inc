class_name StreetShopPanel
extends CanvasLayer
## Comptoir d'une boutique bancale de la rue : l'accueil du vendeur, les
## articles pas chers (un par jour chacun) et ce qui se passe quand on achète.
## Échap ou « Repartir » referme le comptoir.

signal closed
## Un achat a été tenté (réussi, raté ou refusé : voir `outcome`).
signal purchased(shop_id: StringName, item_id: StringName, outcome: StreetOutcome)

const LAYER: int = 30
const PANEL_WIDTH: float = 660.0
const BUY_PREFIX: String = "Buy_"

var _session: GameSession
var _shop: StreetShop
var _rows: VBoxContainer
var _result: Label
var _title: Label
var _greeting: Label
var _built: bool = false


func _init() -> void:
	layer = LAYER
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(shop: StreetShop, session: GameSession, rng: RandomNumberGenerator) -> void:
	_build_once()
	_shop = shop
	_session = session
	_title.text = shop.name
	_title.add_theme_color_override("font_color", shop.color.lightened(0.25))
	_greeting.text = ""
	if not shop.greetings.is_empty():
		_greeting.text = "« %s »" % shop.greetings[rng.randi_range(0, shop.greetings.size() - 1)]
	_result.text = ""
	_fill_rows()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func shop() -> StreetShop:
	return _shop


## Achète un article (aussi utilisé par les tests). Renvoie le résultat.
func buy(item_id: StringName) -> StreetOutcome:
	var outcome: StreetOutcome = _session.buy_street_item(_shop.id, item_id)
	if not outcome.error.is_empty():
		_result.text = outcome.error
		_result.add_theme_color_override("font_color", UiKit.PINK)
	else:
		_result.text = outcome.text
		_result.add_theme_color_override("font_color", UiKit.MINT if outcome.success else UiKit.GOLD)
	_fill_rows()
	purchased.emit(_shop.id, item_id, outcome)
	return outcome


func last_result() -> String:
	return _result.text


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(InputActions.PAUSE_MENU) or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _build_once() -> void:
	if _built:
		return
	_built = true
	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.add_child(UiKit.dim(0.6))
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel: PanelContainer = UiKit.glass_panel(22, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	_title = UiKit.label("", 28, UiKit.TEXT, UiKit.FONT_BLACK)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_greeting = UiKit.label("", 16, UiKit.TEXT_MUTED)
	_greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_greeting)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 10)
	scroll.add_child(_rows)
	_result = UiKit.label("", 17, UiKit.MINT, UiKit.FONT_BOLD)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.custom_minimum_size = Vector2(PANEL_WIDTH - 44, 0)
	column.add_child(_result)
	var leave: Button = UiKit.menu_button("Repartir (Échap)", false, 48)
	leave.name = "Close"
	leave.pressed.connect(close)
	column.add_child(leave)


func _fill_rows() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var company: Company = _session.company
	var day: int = _session.time.clock.day() if _session.time != null else 0
	for item: StreetItem in _shop.items:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var text: VBoxContainer = VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label: Label = UiKit.label(item.name, 18, UiKit.TEXT, UiKit.FONT_BOLD)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(name_label)
		var description: Label = UiKit.label(item.description, 14, UiKit.TEXT_MUTED)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(description)
		row.add_child(text)
		var available: bool = company == null or company.street.can_buy(_shop.id, item.id, day)
		var button: Button = UiKit.menu_button(Money.format(item.price_cents) if available else "Déjà pris", available, 48)
		button.name = BUY_PREFIX + String(item.id)
		button.custom_minimum_size.x = 150
		button.disabled = not available
		button.pressed.connect(buy.bind(item.id))
		row.add_child(button)
		_rows.add_child(row)
