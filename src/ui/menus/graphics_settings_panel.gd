class_name GraphicsSettingsPanel
extends PanelContainer
## Écran « Graphismes » du menu pause : préréglage et réglages détaillés. Chaque
## choix est appliqué tout de suite ; toucher un réglage détaillé passe le
## préréglage en Personnalisé.

signal settings_changed(settings: GraphicsSettings)
signal back_pressed

const PRESET: StringName = &"preset"
const RENDER_SCALE: StringName = &"render_scale"
const MSAA: StringName = &"msaa"
const SHADOWS: StringName = &"shadows"
const GLOW: StringName = &"glow"
const MAX_FPS: StringName = &"max_fps"
const VSYNC: StringName = &"vsync"
const UI_SCALE: StringName = &"ui_scale"
const WINDOW_MODE: StringName = &"window_mode"
const SCREEN_AA: StringName = &"screen_aa"
const AMBIENT_OCCLUSION: StringName = &"ambient_occlusion"
const INDIRECT_LIGHT: StringName = &"indirect_light"
const VOLUMETRIC_FOG: StringName = &"volumetric_fog"
const VOLUME: StringName = &"volume"
## Réglages qui n'existent qu'en rendu Forward+ (ordinateur).
const ADVANCED_KEYS: Array[StringName] = [AMBIENT_OCCLUSION, INDIRECT_LIGHT, VOLUMETRIC_FOG]

const PRESET_LABELS: PackedStringArray = ["Bas", "Moyen", "Élevé", "Personnalisé", "Ultra"]
const WINDOW_LABELS: PackedStringArray = ["Fenêtre", "Plein écran", "Plein écran exclusif"]
const SCREEN_AA_LABELS: PackedStringArray = ["Désactivé", "FXAA", "TAA"]
const MSAA_LABELS: PackedStringArray = ["Désactivé", "MSAA 2x", "MSAA 4x"]
const SHADOW_LABELS: PackedStringArray = ["Désactivées", "Soleil seulement", "Toutes"]
const TOGGLE_LABELS: PackedStringArray = ["Désactivée", "Activée"]
const FPS_LABELS: PackedStringArray = ["30", "60", "Illimitées"]
const WIDTH: float = 640.0

var _settings: GraphicsSettings = GraphicsSettings.new()
var _pickers: Dictionary[StringName, OptionButton] = {}
var _titles: Dictionary[StringName, Label] = {}
var _syncing: bool = false
var _scroll: ScrollContainer
var _rows: VBoxContainer


func _init() -> void:
	name = "GraphicsSettings"
	visible = false
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_stylebox_override("panel", UiKit.glass(20, 26))
	# Sur un petit écran (téléphone, interface agrandie), la liste défile.
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var rows: VBoxContainer = OsStyle.column(12)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(rows)
	_rows = rows
	rows.add_child(UiKit.label("Graphismes et son", 30, UiKit.TEXT, UiKit.FONT_BLACK))
	var intro: Label = OsStyle.label("Moins de détails, plus d'images par seconde. Et un téléphone moins chaud.",
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true)
	# Largeur fixe : un texte qui passe à la ligne sans largeur annonce une
	# hauteur énorme, et la liste prendrait toute la hauteur de l'écran.
	intro.custom_minimum_size = Vector2(WIDTH - 80.0, 0)
	rows.add_child(intro)
	var image: GridContainer = _section(rows, "Image")
	_add_row(image, PRESET, "Préréglage", PRESET_LABELS)
	_add_row(image, WINDOW_MODE, "Affichage (F11)", WINDOW_LABELS)
	_add_row(image, RENDER_SCALE, "Définition 3D", _scale_labels())
	_add_row(image, MSAA, "Anti-crénelage", MSAA_LABELS)
	_add_row(image, SCREEN_AA, "Lissage de l'image", SCREEN_AA_LABELS)
	var light: GridContainer = _section(rows, "Lumière et effets")
	_add_row(light, SHADOWS, "Ombres", SHADOW_LABELS)
	_add_row(light, GLOW, "Lueur des écrans", TOGGLE_LABELS)
	_add_row(light, AMBIENT_OCCLUSION, "Occlusion ambiante", TOGGLE_LABELS)
	_add_row(light, INDIRECT_LIGHT, "Éclairage indirect", TOGGLE_LABELS)
	_add_row(light, VOLUMETRIC_FOG, "Brouillard volumétrique", TOGGLE_LABELS)
	var comfort: GridContainer = _section(rows, "Fluidité, interface et son")
	_add_row(comfort, MAX_FPS, "Images par seconde", FPS_LABELS)
	_add_row(comfort, VSYNC, "Synchro verticale", TOGGLE_LABELS)
	_add_row(comfort, UI_SCALE, "Taille de l'interface", _ui_scale_labels())
	_add_row(comfort, VOLUME, "Volume des sons", _volume_labels())
	_hide_unsupported()
	var back: Button = OsStyle.button("Retour")
	back.name = "Back"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(func() -> void: back_pressed.emit())
	rows.add_child(back)


## Titre de groupe et sa grille « libellé, choix ».
func _section(rows: VBoxContainer, title: String) -> GridContainer:
	rows.add_child(OsStyle.section(title))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	rows.add_child(grid)
	return grid


func show_settings(settings: GraphicsSettings) -> void:
	_settings = settings.duplicate_settings()
	_sync_pickers()
	_fit.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		_fit.call_deferred()


## Hauteur de la liste : tout son contenu si l'écran le permet, sinon la
## place disponible (la liste défile alors au doigt ou à la molette).
func _fit() -> void:
	if not is_inside_tree() or _rows == null:
		return
	var room: float = get_viewport_rect().size.y - 80.0
	_scroll.custom_minimum_size = Vector2(0, minf(_rows.get_combined_minimum_size().y, room))


func current_settings() -> GraphicsSettings:
	return _settings.duplicate_settings()


## Choisit une option comme le ferait le joueur (utile aux tests).
func choose(key: StringName, index: int) -> void:
	_pickers[key].select(index)
	_on_selected(key, index)


func _add_row(grid: GridContainer, key: StringName, title: String, labels: PackedStringArray) -> void:
	var title_label: Label = OsStyle.label(title, OsStyle.SIZE_BODY, OsStyle.TEXT)
	title_label.custom_minimum_size = Vector2(240, 0)
	grid.add_child(title_label)
	_titles[key] = title_label
	var picker: OptionButton = OsStyle.option_button()
	picker.name = String(key)
	picker.custom_minimum_size = Vector2(230, 36)
	for text: String in labels:
		picker.add_item(text)
	picker.item_selected.connect(func(index: int) -> void: _on_selected(key, index))
	grid.add_child(picker)
	_pickers[key] = picker


func _on_selected(key: StringName, index: int) -> void:
	if _syncing:
		return
	match key:
		PRESET:
			if index != GraphicsSettings.Preset.CUSTOM:
				_settings.apply_preset(index as GraphicsSettings.Preset)
			else:
				_settings.preset = GraphicsSettings.Preset.CUSTOM
		RENDER_SCALE:
			_settings.render_scale = GraphicsSettings.RENDER_SCALES[index]
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		MSAA:
			_settings.msaa = GraphicsSettings.MSAA_LEVELS[index]
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		SHADOWS:
			_settings.shadows = index as GraphicsSettings.Shadows
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		GLOW:
			_settings.glow = index == 1
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		MAX_FPS:
			_settings.max_fps = GraphicsSettings.FPS_LIMITS[index]
		VSYNC:
			_settings.vsync = index == 1
		UI_SCALE:
			_settings.ui_scale = GraphicsSettings.UI_SCALES[index]
		WINDOW_MODE:
			_settings.window_mode = index as GraphicsSettings.WindowMode
		SCREEN_AA:
			_settings.screen_aa = index as GraphicsSettings.ScreenAA
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		AMBIENT_OCCLUSION:
			_settings.ambient_occlusion = index == 1
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		INDIRECT_LIGHT:
			_settings.indirect_light = index == 1
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		VOLUMETRIC_FOG:
			_settings.volumetric_fog = index == 1
			_settings.preset = GraphicsSettings.Preset.CUSTOM
		VOLUME:
			_settings.volume = GraphicsSettings.VOLUMES[index]
	_sync_pickers()
	settings_changed.emit(_settings.duplicate_settings())


func _sync_pickers() -> void:
	_syncing = true
	_pickers[PRESET].select(_settings.preset)
	_pickers[RENDER_SCALE].select(GraphicsSettings.RENDER_SCALES.find(_settings.render_scale))
	_pickers[MSAA].select(GraphicsSettings.MSAA_LEVELS.find(_settings.msaa))
	_pickers[SHADOWS].select(_settings.shadows)
	_pickers[GLOW].select(1 if _settings.glow else 0)
	_pickers[MAX_FPS].select(GraphicsSettings.FPS_LIMITS.find(_settings.max_fps))
	_pickers[VSYNC].select(1 if _settings.vsync else 0)
	_pickers[UI_SCALE].select(GraphicsSettings.UI_SCALES.find(_settings.ui_scale))
	_pickers[WINDOW_MODE].select(_settings.window_mode)
	_pickers[SCREEN_AA].select(_settings.screen_aa)
	_pickers[AMBIENT_OCCLUSION].select(1 if _settings.ambient_occlusion else 0)
	_pickers[INDIRECT_LIGHT].select(1 if _settings.indirect_light else 0)
	_pickers[VOLUMETRIC_FOG].select(1 if _settings.volumetric_fog else 0)
	_pickers[VOLUME].select(GraphicsSettings.VOLUMES.find(_settings.volume))
	_syncing = false


## Cache ce que la plateforme ne gère pas : le mode de fenêtre hors ordinateur,
## les effets avancés et le TAA hors rendu Forward+.
func _hide_unsupported() -> void:
	var hidden: Array[StringName] = []
	if OS.has_feature("mobile") or OS.has_feature("web"):
		hidden.append(WINDOW_MODE)
	if VrMode.active:
		# Le casque impose sa cadence, et la fenêtre n'est qu'une copie.
		hidden.append_array([WINDOW_MODE, MAX_FPS, VSYNC])
		_pickers[SCREEN_AA].set_item_disabled(GraphicsSettings.ScreenAA.TAA, true)
	if not GraphicsApplier.is_forward_plus() and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		hidden.append_array(ADVANCED_KEYS)
		_pickers[SCREEN_AA].set_item_disabled(GraphicsSettings.ScreenAA.TAA, true)
	# En Compatibilité (web), le lissage de l'image n'existe pas : rien à régler.
	if not GraphicsApplier.supports_screen_aa() and DisplayServer.get_name() != "headless":
		hidden.append(SCREEN_AA)
	for key: StringName in hidden:
		_titles[key].visible = false
		_pickers[key].visible = false


static func _scale_labels() -> PackedStringArray:
	var labels: PackedStringArray = []
	for factor: float in GraphicsSettings.RENDER_SCALES:
		labels.append("%d %%" % roundi(factor * 100.0))
	return labels


static func _ui_scale_labels() -> PackedStringArray:
	var labels: PackedStringArray = []
	for factor: float in GraphicsSettings.UI_SCALES:
		labels.append("%d %%" % roundi(factor * 100.0))
	return labels


static func _volume_labels() -> PackedStringArray:
	var labels: PackedStringArray = []
	for level: float in GraphicsSettings.VOLUMES:
		labels.append("Muet" if is_zero_approx(level) else "%d %%" % roundi(level * 100.0))
	return labels
