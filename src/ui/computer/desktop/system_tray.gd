class_name SystemTray
extends HBoxContainer
## Zone de notification de la barre des tâches : vitesse du temps, trésorerie,
## réputation et horloge du jeu.

var _speed: Label
var _cash: Label
var _reputation: Label
var _clock: Label


func _init() -> void:
	name = "Tray"
	add_theme_constant_override("separation", 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed = _add("Speed", OsStyle.TEXT_MUTED, "Vitesse du temps (Espace : pause, 1, 2, 3 : vitesse)")
	_cash = _add("Cash", OsStyle.SUCCESS, "Trésorerie")
	_reputation = _add("Reputation", OsStyle.ACCENT, "Réputation")
	_clock = _add("Clock", OsStyle.TEXT, "Heure du jeu")


func set_clock(clock: GameClock) -> void:
	_clock.text = clock.format()


func set_speed(speed: TimeScale.Speed) -> void:
	_speed.text = GameHud.SPEED_LABELS[speed]


func set_company(company: Company) -> void:
	var balance: int = company.ledger.balance_cents()
	_cash.text = Money.format(balance)
	_cash.add_theme_color_override("font_color", OsStyle.SUCCESS if balance >= 0 else OsStyle.DANGER)
	_reputation.text = "Réputation %.0f · %s" % [company.reputation.value(), company.reputation.label()]


func cash_text() -> String:
	return _cash.text


func clock_text() -> String:
	return _clock.text


func _add(node_name: String, color: Color, tooltip: String) -> Label:
	var result: Label = OsStyle.label("", OsStyle.SIZE_SMALL, color)
	result.name = node_name
	result.tooltip_text = tooltip
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(result)
	return result
