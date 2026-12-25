class_name GameHud
extends CanvasLayer
## Interface en jeu, en verre fumé aux couleurs du logo : carte de l'entreprise
## (palier, réputation, objectif), carte d'état (heure, vitesse, trésorerie),
## réticule, invite d'interaction, messages brefs, aide des commandes et fondu
## au noir (sommeil). Tout est construit en code.

## Vitesse du temps en toutes lettres (barre système du PC).
## Chaque notification affichée (pour les retours sonores).
signal toast_shown(text: String)

const SPEED_LABELS: Dictionary[TimeScale.Speed, String] = {
	TimeScale.Speed.PAUSED: "❚❚  Pause",
	TimeScale.Speed.X1: "▶  x1",
	TimeScale.Speed.X2: "▶▶  x2",
	TimeScale.Speed.X3: "▶▶▶  x3",
}
const FADE_SECONDS: float = 0.7
const MARGIN: float = 18.0
const Crosshair: GDScript = preload("res://src/ui/hud/crosshair.gd")

var _company_card: HudCompanyCard
var _status_card: HudStatusCard
var _crosshair: Control
var _prompt: PanelContainer
var _prompt_label: Label
var _toasts: HudToasts
var _hint: HudControlsHint
var _build_label: Label
var _fade: ColorRect


## Haut de la carte de l'heure au tactile, sous la rangée de boutons du coin.
const TOUCH_TOP: float = 140.0


func _ready() -> void:
	_company_card = HudCompanyCard.new()
	_company_card.position = Vector2(MARGIN, MARGIN)
	add_child(_company_card)
	_status_card = HudStatusCard.new()
	_status_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status_card.offset_right = -MARGIN
	# Au tactile, les boutons pause, vitesse et menu occupent le coin : la
	# carte de l'heure passe dessous.
	_status_card.offset_top = TOUCH_TOP if TouchInput.is_enabled() else MARGIN
	add_child(_status_card)
	_build_crosshair()
	_build_prompt()
	_toasts = HudToasts.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_left = -400
	_toasts.offset_right = 400
	_toasts.offset_bottom = -96
	add_child(_toasts)
	_hint = HudControlsHint.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = MARGIN
	_hint.offset_bottom = -MARGIN
	_hint.visible = not TouchInput.is_enabled()
	add_child(_hint)
	_build_label = UiKit.label("", 11, Color(UiKit.TEXT_FAINT, 0.7))
	_build_label.name = "BuildInfo"
	_build_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_build_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_build_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_label.offset_right = -MARGIN
	_build_label.offset_bottom = -8
	_build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_build_label)
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func _build_crosshair() -> void:
	_crosshair = Control.new()
	_crosshair.name = "Crosshair"
	_crosshair.set_script(Crosshair)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -8
	_crosshair.offset_top = -8
	_crosshair.offset_right = 8
	_crosshair.offset_bottom = 8
	add_child(_crosshair)


func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	_prompt.name = "Prompt"
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_stylebox_override("panel", UiKit.glass(999, 10))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = 44
	_prompt.offset_bottom = 44
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.add_child(row)
	row.add_child(UiKit.keycap("E", 14))
	_prompt_label = UiKit.label("", 16, UiKit.TEXT, UiKit.FONT_BOLD)
	_prompt_label.name = "PromptLabel"
	row.add_child(_prompt_label)
	_prompt.visible = false
	add_child(_prompt)


func set_build_info(version: String, data_status: String, data_ok: bool) -> void:
	_build_label.text = "%s · %s" % [version, data_status]
	if not data_ok:
		_build_label.add_theme_color_override("font_color", UiKit.PINK)


func set_clock(clock: GameClock) -> void:
	_status_card.set_clock(clock)


func set_speed(speed: TimeScale.Speed) -> void:
	_status_card.set_speed(speed)


## Trésorerie de la carte d'état, en rose si elle est négative.
func set_cash(balance_cents: int, sandbox: bool = false) -> void:
	_status_card.set_cash(balance_cents, sandbox)


func cash_text() -> String:
	return _status_card.shown_text()


## Palier, réputation, mails non lus et objectif en cours.
func set_company(company: Company) -> void:
	_company_card.show_company(company)


func set_goal_hidden(value: bool) -> void:
	_company_card.set_goal_hidden(value)


func goal_text() -> String:
	return _company_card.goal_text()


func set_prompt(text: String) -> void:
	_prompt.visible = not text.is_empty()
	_prompt_label.text = text
	# Recentre la pilule sur sa nouvelle largeur.
	_prompt.reset_size()
	_prompt.offset_left = -_prompt.get_combined_minimum_size().x * 0.5
	_prompt.offset_right = _prompt.get_combined_minimum_size().x * 0.5


func set_crosshair_visible(value: bool) -> void:
	_crosshair.visible = value


func show_toast(text: String) -> void:
	_toasts.push(text)
	toast_shown.emit(text)


func last_toast() -> String:
	return _toasts.last_text()


## Dans le casque, seuls les messages servent (la montre donne le reste). Ils
## passent au milieu de l'écran virtuel, loin des morceaux des autres écrans.
func use_headset_layout() -> void:
	for card: CanvasItem in [_company_card, _status_card, _crosshair, _prompt, _hint, _build_label]:
		card.modulate.a = 0.0
	# Chaque morceau est découpé à part : les messages se rangent là où rien
	# d'autre ne s'affiche, entre la liste de l'établi et la fiche du bas.
	_toasts.offset_left = -240
	_toasts.offset_right = 560
	_toasts.offset_bottom = -170


func toasts() -> HudToasts:
	return _toasts


func prompt_text() -> String:
	return _prompt_label.text if _prompt.visible else ""


## Noirceur du fondu en cours, de 0 à 1 (le casque a son propre rideau).
func darkness() -> float:
	return _fade.color.a


## Fondu vers le noir (`to_black`) ou depuis le noir. Attendre `finished`.
func fade(to_black: bool) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0 if to_black else 0.0, FADE_SECONDS)
	return tween
