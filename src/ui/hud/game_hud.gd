class_name GameHud
extends CanvasLayer
## Interface en jeu : heure et vitesse, réticule, invite d'interaction, messages
## brefs, aide des commandes et fondu au noir (sommeil).

const SPEED_LABELS: Dictionary[TimeScale.Speed, String] = {
	TimeScale.Speed.PAUSED: "❚❚  Pause",
	TimeScale.Speed.X1: "▶  x1",
	TimeScale.Speed.X2: "▶▶  x2",
	TimeScale.Speed.X3: "▶▶▶  x3",
}
const TOAST_SECONDS: float = 2.6
const HINT_SECONDS: float = 9.0
const FADE_SECONDS: float = 0.7

const CASH_COLOR: Color = Color(0.55, 0.85, 0.62)
const DEBT_COLOR: Color = Color(0.95, 0.45, 0.4)

@onready var _version_label: Label = %VersionLabel
@onready var _data_label: Label = %DataLabel
@onready var _clock_label: Label = %ClockLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _cash_label: Label = %CashLabel
@onready var _crosshair: Control = %Crosshair
@onready var _prompt: PanelContainer = %Prompt
@onready var _prompt_label: Label = %PromptLabel
@onready var _toast: Label = %Toast
@onready var _hint: Label = %Hint
@onready var _fade: ColorRect = %Fade

var _toast_tween: Tween = null


func _ready() -> void:
	_prompt.visible = false
	_toast.modulate.a = 0.0
	_fade.color.a = 0.0
	var hint_tween: Tween = create_tween()
	hint_tween.tween_interval(HINT_SECONDS)
	hint_tween.tween_property(_hint, "modulate:a", 0.0, 1.0)


func set_build_info(version: String, data_status: String, data_ok: bool) -> void:
	_version_label.text = version
	_data_label.text = data_status
	if not data_ok:
		_data_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4))


func set_clock(clock: GameClock) -> void:
	_clock_label.text = clock.format()


func set_speed(speed: TimeScale.Speed) -> void:
	_speed_label.text = SPEED_LABELS[speed]


## Trésorerie affichée sous l'horloge, en rouge si elle est négative.
func set_cash(balance_cents: int, sandbox: bool = false) -> void:
	_cash_label.text = "∞  Sandbox" if sandbox else Money.format(balance_cents)
	_cash_label.add_theme_color_override("font_color", CASH_COLOR if balance_cents >= 0 else DEBT_COLOR)


func set_prompt(text: String) -> void:
	_prompt.visible = not text.is_empty()
	_prompt_label.text = text


func set_crosshair_visible(value: bool) -> void:
	_crosshair.visible = value


func show_toast(text: String) -> void:
	_toast.text = text
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(TOAST_SECONDS)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


## Fondu vers le noir (`to_black`) ou depuis le noir. Attendre `finished`.
func fade(to_black: bool) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0 if to_black else 0.0, FADE_SECONDS)
	return tween
