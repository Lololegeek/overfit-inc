class_name FittedScroll
extends ScrollContainer
## Liste qui prend la hauteur de son contenu tant que l'écran le permet, puis
## défile (au doigt, à la molette) sur un petit écran : téléphone ou casque.

## Hauteur gardée pour ce qui entoure la liste.
var _reserved: float = 80.0
var _content: Control


static func create(content: Control, reserved: float = 80.0) -> FittedScroll:
	var scroll: FittedScroll = FittedScroll.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll._reserved = reserved
	scroll._content = content
	# La barre de défilement ne doit pas toucher le contenu.
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 14)
	scroll.add_child(margin)
	margin.add_child(content)
	content.minimum_size_changed.connect(scroll._fit)
	return scroll


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if is_inside_tree():
		var room: float = maxf(get_viewport_rect().size.y - _reserved, 120.0)
		custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, room)
