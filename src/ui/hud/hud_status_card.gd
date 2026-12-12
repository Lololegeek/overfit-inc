class_name HudStatusCard
extends PanelContainer
## Carte d'état en haut à droite du HUD : heure en grand, jour et avancée de la
## journée, vitesse du temps, trésorerie animée avec l'écart qui s'envole.

const SPEEDS: Array[TimeScale.Speed] = [TimeScale.Speed.PAUSED, TimeScale.Speed.X1, TimeScale.Speed.X2, TimeScale.Speed.X3]
const SPEED_GLYPHS: Dictionary[TimeScale.Speed, String] = {
	TimeScale.Speed.PAUSED: "❚❚",
	TimeScale.Speed.X1: "▶",
	TimeScale.Speed.X2: "▶▶",
	TimeScale.Speed.X3: "▶▶▶",
}
const COUNT_SECONDS: float = 0.6

var clock_label: Label
var day_label: Label
var cash_label: Label
var _day_bar: ProgressBar
var _speed_chips: Dictionary[TimeScale.Speed, Label] = {}
var _shown_cents: float = 0.0
var _target_cents: int = 0
var _sandbox: bool = false
var _count_tween: Tween = null
var _first_cash: bool = true


func _init() -> void:
	name = "StatusCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.glass(16, 14))
	custom_minimum_size = Vector2(250, 0)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	add_child(rows)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	rows.add_child(top)
	clock_label = UiKit.label("08:00", 32, UiKit.TEXT, UiKit.FONT_BLACK)
	clock_label.name = "ClockLabel"
	top.add_child(clock_label)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 2)
	top.add_child(side)
	day_label = UiKit.label("Jour 1", 14, UiKit.TEXT_MUTED, UiKit.FONT_BOLD)
	day_label.name = "DayLabel"
	day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side.add_child(day_label)
	var chips: HBoxContainer = HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.add_theme_constant_override("separation", 6)
	side.add_child(chips)
	for speed: TimeScale.Speed in SPEEDS:
		var chip: Label = UiKit.label(SPEED_GLYPHS[speed], 11, UiKit.TEXT_FAINT, UiKit.FONT_BOLD)
		chips.add_child(chip)
		_speed_chips[speed] = chip
	_day_bar = UiKit.progress_bar(4, UiKit.CYAN)
	_day_bar.name = "DayBar"
	rows.add_child(_day_bar)
	cash_label = UiKit.label("0 €", 22, UiKit.MINT, UiKit.FONT_BOLD)
	cash_label.name = "CashLabel"
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rows.add_child(cash_label)


func set_clock(clock: GameClock) -> void:
	clock_label.text = "%02d:%02d" % [clock.hour(), clock.minute()]
	day_label.text = "Jour %d" % (clock.day() + 1)
	_day_bar.value = clock.day_fraction()


func set_speed(speed: TimeScale.Speed) -> void:
	for key: TimeScale.Speed in _speed_chips:
		var chip: Label = _speed_chips[key]
		var active: bool = key == speed
		chip.add_theme_color_override("font_color", (UiKit.GOLD if key == TimeScale.Speed.PAUSED else UiKit.CYAN) if active else Color(UiKit.TEXT_FAINT, 0.6))


## Trésorerie : le chiffre défile jusqu'à la nouvelle valeur et l'écart s'envole.
func set_cash(balance_cents: int, sandbox: bool) -> void:
	_sandbox = sandbox
	if sandbox:
		_target_cents = balance_cents
		cash_label.text = "∞  Sandbox"
		cash_label.add_theme_color_override("font_color", UiKit.GOLD)
		return
	var delta: int = balance_cents - _target_cents
	_target_cents = balance_cents
	if _first_cash or not is_inside_tree():
		_first_cash = false
		_show_cents(float(balance_cents))
		return
	if delta == 0:
		return
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	_count_tween = create_tween()
	_count_tween.tween_method(_show_cents, _shown_cents, float(balance_cents), COUNT_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_float_delta(delta)


func shown_text() -> String:
	return cash_label.text


func _show_cents(value: float) -> void:
	_shown_cents = value
	if _sandbox:
		return
	var cents: int = roundi(value)
	# En fin d'animation, on affiche exactement la valeur cible.
	if absf(value - float(_target_cents)) < 1.0:
		cents = _target_cents
	cash_label.text = Money.format(cents)
	cash_label.add_theme_color_override("font_color", UiKit.MINT if cents >= 0 else UiKit.PINK)


func _float_delta(delta: int) -> void:
	var bubble: Label = UiKit.label(Money.format_signed(delta), 15, UiKit.MINT if delta > 0 else UiKit.PINK, UiKit.FONT_BOLD)
	bubble.top_level = true
	add_child(bubble)
	var start: Vector2 = cash_label.global_position + Vector2(cash_label.size.x - 120.0, cash_label.size.y)
	bubble.global_position = start
	bubble.size = Vector2(120, 20)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var tween: Tween = bubble.create_tween().set_parallel(true)
	tween.tween_property(bubble, "global_position:y", start.y + 26.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(bubble, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tween.chain().tween_callback(bubble.queue_free)
