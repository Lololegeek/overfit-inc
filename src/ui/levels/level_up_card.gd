class_name LevelUpCard
extends CanvasLayer
## Grand écran « Niveau supérieur ! » : le nouveau niveau, sa phrase, chaque
## appli ou activité qui arrive avec son icône, et ce qu'apporte le suivant.
## Il se ferme d'un clic, d'un appui sur E, Entrée ou Échap, ou tout seul.

signal closed

const SHOW_SECONDS: float = 9.0
const ICON_SIDE: float = 46.0

var _panel: PanelContainer
var _dim: ColorRect
var _rows: VBoxContainer
var _number: Label
var _title: Label
var _text: Label
var _features: VBoxContainer
var _next: Label
var _timer: float = 0.0
var _features_shown: Array[StringName] = []


func _init() -> void:
	name = "LevelUpCard"
	layer = 60
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_dim = UiKit.dim(0.45)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_click)
	add_child(_dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = Vector2(560, 0)
	_panel.add_theme_stylebox_override("panel", UiKit.glass(22, 28, Color(0.06, 0.05, 0.13, 0.94), Color(UiKit.CYAN, 0.55)))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_click)
	center.add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	_panel.add_child(_rows)
	var head: Label = UiKit.label("NIVEAU SUPÉRIEUR !", 16, UiKit.CYAN, UiKit.FONT_BOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(head)
	_number = UiKit.label("", 64, UiKit.TEXT, UiKit.FONT_BLACK)
	_number.name = "Number"
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(_number)
	_title = UiKit.label("", 26, UiKit.GOLD, UiKit.FONT_BLACK)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(_title)
	_text = UiKit.label("", 17, UiKit.TEXT_MUTED)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(500, 0)
	_rows.add_child(_text)
	_features = VBoxContainer.new()
	_features.name = "Features"
	_features.add_theme_constant_override("separation", 8)
	_rows.add_child(_features)
	_next = UiKit.label("", 15, UiKit.TEXT_FAINT)
	_next.name = "Next"
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next.custom_minimum_size = Vector2(500, 0)
	_rows.add_child(_next)
	var hint: Label = UiKit.label("Touchez pour continuer" if TouchInput.is_enabled() else "Cliquez ou appuyez sur E pour continuer",
			13, UiKit.TEXT_FAINT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(hint)


## Montre le niveau `number` avec tout ce qu'apportent les niveaux `from` à `number`.
func show_level(catalog: LevelCatalog, from: int, number: int) -> void:
	var def: LevelDef = catalog.at(number)
	_number.text = "%d" % number
	_title.text = def.title
	_text.text = def.text
	for child: Node in _features.get_children():
		_features.remove_child(child)
		child.queue_free()
	_features_shown.clear()
	for level_number: int in range(from, number + 1):
		for feature: StringName in catalog.at(level_number).unlocks:
			_features_shown.append(feature)
			_features.add_child(_feature_row(feature))
	if _features_shown.is_empty():
		_features.add_child(UiKit.label("Pas de nouvelle appli : juste la gloire.", 16, UiKit.TEXT_MUTED))
	_next.text = next_text(catalog, number)
	_timer = SHOW_SECONDS
	visible = true
	UiKit.reveal(_panel, 0.0, 0.85)


static func next_text(catalog: LevelCatalog, number: int) -> String:
	for later: int in range(number + 1, catalog.size() + 1):
		var def: LevelDef = catalog.at(later)
		if not def.unlocks.is_empty():
			return "Ensuite, niveau %d (%s) : %s." % [later, def.title, LevelFeatures.names(def.unlocks)]
	return "Tout est débloqué."


func features_shown() -> Array[StringName]:
	return _features_shown.duplicate()


func title_text() -> String:
	return _title.text


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		close()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _on_click(event: InputEvent) -> void:
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		close()


func _feature_row(feature: StringName) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.glass(14, 10, Color(LevelFeatures.color(feature), 0.12), Color(LevelFeatures.color(feature), 0.45)))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(LevelFeatures.icon(feature, ICON_SIDE))
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(UiKit.label(LevelFeatures.title(feature), 18, UiKit.TEXT, UiKit.FONT_BOLD))
	var line: Label = UiKit.label(LevelFeatures.line(feature), 14, UiKit.TEXT_MUTED)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(line)
	return card
