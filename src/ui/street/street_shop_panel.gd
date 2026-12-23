class_name StreetShopPanel
extends CanvasLayer
## Comptoir d'une boutique bancale de la rue : l'accueil du vendeur, les
## articles pas chers (un par jour chacun) et ce qui se passe quand on achète.
## Échap ou « Repartir » referme le comptoir.

signal closed
## Un achat a été tenté (réussi, raté ou refusé : voir `outcome`).
signal purchased(shop_id: StringName, item_id: StringName, outcome: StreetOutcome)

const LAYER: int = 30
const PANEL_WIDTH: float = 760.0
const BUY_PREFIX: String = "Buy_"

var _session: GameSession
var _shop: StreetShop
var _rows: VBoxContainer
var _result: Label
var _title: Label
var _greeting: Label
var _banner: PanelContainer
var _vendor: CenterContainer
var _receipt: PanelContainer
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
	_title.add_theme_color_override("font_color", Color(1, 1, 1))
	_banner.add_theme_stylebox_override("panel", _banner_box(shop.color))
	for child: Node in _vendor.get_children():
		child.queue_free()
	_vendor.add_child(OsAvatar.create(shop.name, 76, shop.color))
	_greeting.text = ""
	if not shop.greetings.is_empty():
		_greeting.text = "« %s »" % shop.greetings[rng.randi_range(0, shop.greetings.size() - 1)]
	_greeting.get_parent().get_parent().visible = not _greeting.text.is_empty()
	_result.text = ""
	_receipt.visible = false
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
	var tint: Color = UiKit.PINK
	if not outcome.error.is_empty():
		_result.text = outcome.error
	else:
		_result.text = outcome.text
		tint = UiKit.MINT if outcome.success else UiKit.GOLD
	_result.add_theme_color_override("font_color", tint.lightened(0.2))
	var box: StyleBoxFlat = UiKit.glass(14, 14)
	box.bg_color = Color(tint, 0.1)
	box.border_color = Color(tint, 0.6)
	box.set_border_width_all(1)
	box.border_width_left = 4
	_receipt.add_theme_stylebox_override("panel", box)
	_receipt.visible = true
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
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	# Bandeau aux couleurs de la boutique : le vendeur, le nom, et ce qu'il dit
	# dans une bulle.
	_banner = PanelContainer.new()
	column.add_child(_banner)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	_banner.add_child(header)
	_vendor = CenterContainer.new()
	header.add_child(_vendor)
	var names: VBoxContainer = VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 8)
	header.add_child(names)
	_title = UiKit.label("", 30, UiKit.TEXT, UiKit.FONT_BLACK)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(_title)
	var bubble: PanelContainer = PanelContainer.new()
	var bubble_box: StyleBoxFlat = UiKit.glass(12, 10)
	bubble_box.bg_color = Color(0, 0, 0, 0.35)
	bubble_box.corner_radius_top_left = 2
	bubble.add_theme_stylebox_override("panel", bubble_box)
	names.add_child(bubble)
	var bubble_line: HBoxContainer = HBoxContainer.new()
	bubble.add_child(bubble_line)
	_greeting = UiKit.label("", 16, UiKit.TEXT)
	_greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_greeting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble_line.add_child(_greeting)
	column.add_child(OsStyle.section("Au comptoir aujourd'hui"))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 320)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 10)
	scroll.add_child(_rows)
	# Le ticket de caisse : ce qui s'est passé au dernier achat.
	_receipt = PanelContainer.new()
	_receipt.visible = false
	column.add_child(_receipt)
	_result = UiKit.label("", 17, UiKit.MINT, UiKit.FONT_BOLD)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.custom_minimum_size = Vector2(PANEL_WIDTH - 80, 0)
	_receipt.add_child(_result)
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
	for index: int in _shop.items.size():
		var item: StreetItem = _shop.items[index]
		var available: bool = company == null or company.street.can_buy(_shop.id, item.id, day)
		var card: PanelContainer = PanelContainer.new()
		var box: StyleBoxFlat = UiKit.glass(14, 14)
		box.bg_color = Color(_shop.color, 0.08) if available else Color(1, 1, 1, 0.03)
		box.border_color = Color(_shop.color, 0.45 if available else 0.12)
		box.set_border_width_all(1)
		card.add_theme_stylebox_override("panel", box)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		# Étiquette numérotée de l'article, à la couleur de la boutique.
		row.add_child(OsGlyphBadge.create(&"", _shop.color, 46, available, str(index + 1)))
		var text: VBoxContainer = VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		var name_label: Label = UiKit.label(item.name, 18, UiKit.TEXT if available else UiKit.TEXT_MUTED, UiKit.FONT_BOLD)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(name_label)
		var description: Label = UiKit.label(item.description, 14, UiKit.TEXT_MUTED)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(description)
		row.add_child(text)
		var button: Button = UiKit.menu_button(Money.format(item.price_cents) if available else "Déjà pris", available, 50)
		button.name = BUY_PREFIX + String(item.id)
		button.custom_minimum_size.x = 150
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = not available
		button.pressed.connect(buy.bind(item.id))
		row.add_child(button)
		_rows.add_child(card)


static func _banner_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(color.darkened(0.45), 0.9)
	box.border_color = Color(color, 0.7)
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.set_corner_radius_all(16)
	box.set_content_margin_all(16)
	box.shadow_color = Color(color, 0.2)
	box.shadow_size = 12
	return box
