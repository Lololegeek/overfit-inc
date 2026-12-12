class_name ComputerOverlay
extends CanvasLayer
## Écran du PC quand le joueur est assis au bureau : Overfit OS, la console de
## gestion (contrats, machine, finances). Les pages se reconstruisent quand la
## partie change, uniquement si l'écran est ouvert.

enum Tab { CONTRACTS, MACHINE, FINANCES }

const TAB_TITLES: Dictionary[Tab, String] = {
	Tab.CONTRACTS: "Contrats",
	Tab.MACHINE: "Machine",
	Tab.FINANCES: "Finances",
}
const MESSAGE_SECONDS: float = 4.0

@onready var _clock_label: Label = %OsClock
@onready var _cash_label: Label = %OsCash
@onready var _reputation_label: Label = %OsReputation
@onready var _tabs: HBoxContainer = %Tabs
@onready var _message: Label = %Message
@onready var _scroll: ScrollContainer = %Scroll
@onready var _contracts_page: ContractsPage = %ContractsPage
@onready var _machine_page: MachinePage = %MachinePage
@onready var _finance_page: FinancePage = %FinancePage

var _session: GameSession
var _current: Tab = Tab.CONTRACTS
var _tab_buttons: Dictionary[Tab, Button] = {}
var _message_tween: Tween


func _ready() -> void:
	visible = false
	for tab: Tab in TAB_TITLES:
		var button: Button = OsStyle.button(TAB_TITLES[tab])
		button.custom_minimum_size = Vector2(120, 0)
		button.pressed.connect(show_tab.bind(tab))
		_tabs.add_child(button)
		_tab_buttons[tab] = button
	_contracts_page.message.connect(_show_message)
	_machine_page.message.connect(_show_message)


func bind(session: GameSession) -> void:
	_session = session
	_contracts_page.bind(session)
	_machine_page.bind(session)
	_finance_page.bind(session)
	session.changed.connect(_on_session_changed)


func open(clock: GameClock) -> void:
	set_clock(clock)
	visible = true
	_message.text = ""
	_refresh()


func close() -> void:
	visible = false


func set_clock(clock: GameClock) -> void:
	_clock_label.text = clock.format()


func current_tab() -> Tab:
	return _current


func show_tab(tab: Tab) -> void:
	_current = tab
	_scroll.scroll_vertical = 0
	_refresh()


func _page(tab: Tab) -> Control:
	match tab:
		Tab.MACHINE:
			return _machine_page
		Tab.FINANCES:
			return _finance_page
	return _contracts_page


func _on_session_changed() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	if _session == null or not _session.is_ready():
		return
	var company: Company = _session.company
	_cash_label.text = Money.format(company.ledger.balance_cents())
	_cash_label.add_theme_color_override("font_color",
			OsStyle.SUCCESS if company.ledger.balance_cents() >= 0 else OsStyle.DANGER)
	_reputation_label.text = "Réputation %.0f · %s" % [company.reputation.value(), company.reputation.label()]
	for tab: Tab in TAB_TITLES:
		var selected: bool = tab == _current
		_page(tab).visible = selected
		_tab_buttons[tab].add_theme_color_override("font_color", OsStyle.TEXT if selected else OsStyle.TEXT_FAINT)
		_tab_buttons[tab].add_theme_stylebox_override("normal",
				OsStyle.panel(Color(1, 1, 1, 0.1 if selected else 0.03), OsStyle.BORDER, 8))
	_tab_buttons[Tab.CONTRACTS].text = "Contrats (%d offre%s)" % [company.offers().size(), "s" if company.offers().size() > 1 else ""]
	match _current:
		Tab.CONTRACTS:
			_contracts_page.refresh()
		Tab.MACHINE:
			_machine_page.refresh()
		Tab.FINANCES:
			_finance_page.refresh()


func _show_message(text: String, is_error: bool) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", OsStyle.DANGER if is_error else OsStyle.SUCCESS)
	_message.modulate.a = 1.0
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(MESSAGE_SECONDS)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.4)
