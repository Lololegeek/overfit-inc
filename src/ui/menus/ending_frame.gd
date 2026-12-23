class_name EndingFrame
extends PanelContainer
## Carte des écrans de fin (victoire, « Vendu ! », faillite), centrée : le
## contenu défile quand l'écran est trop bas pour lui (téléphone, interface
## agrandie) et les boutons restent toujours visibles en bas.

const MARGIN: float = 24.0

## Texte, bilan et courbe (défilent si besoin).
var content: VBoxContainer
## Boutons, toujours visibles.
var footer: VBoxContainer
var _scroll: ScrollContainer
var _rows: VBoxContainer


## Crée la carte, centrée dans `parent`, avec ce style et cette largeur de contenu.
static func create(parent: Node, style: StyleBox, width: float) -> EndingFrame:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var frame: EndingFrame = EndingFrame.new()
	frame.name = "EndingFrame"
	frame.add_theme_stylebox_override("panel", style)
	frame._rows = OsStyle.column(14)
	frame.add_child(frame._rows)
	frame._scroll = ScrollContainer.new()
	frame._scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame._rows.add_child(frame._scroll)
	frame.content = OsStyle.column(14)
	frame.content.custom_minimum_size = Vector2(width, 0)
	frame.content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame._scroll.add_child(frame.content)
	frame.footer = OsStyle.column(10)
	frame._rows.add_child(frame.footer)
	center.add_child(frame)
	return frame


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	content.minimum_size_changed.connect(fit)
	fit.call_deferred()


## Hauteur de la partie qui défile : tout le contenu, sans que la carte dépasse l'écran.
func fit() -> void:
	if not is_inside_tree():
		return
	var wanted: Vector2 = content.get_combined_minimum_size()
	var panel: StyleBox = get_theme_stylebox("panel")
	var chrome: float = footer.get_combined_minimum_size().y + 14.0 + (panel.get_minimum_size().y if panel != null else 0.0)
	var room: float = get_viewport().get_visible_rect().size.y - MARGIN * 2.0 - chrome
	_scroll.custom_minimum_size = Vector2(wanted.x, minf(wanted.y, maxf(room, 160.0)))
	_scroll.scroll_vertical = 0


func is_scrolling() -> bool:
	return content.get_combined_minimum_size().y > _scroll.custom_minimum_size.y + 1.0
