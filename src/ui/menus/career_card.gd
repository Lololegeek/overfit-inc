class_name CareerCard
extends RefCounted
## Bilan de fin de partie affiché par les écrans de victoire et de faillite :
## le titre gagné, sa petite phrase et les chiffres de la partie en tuiles.

const COLUMNS: int = 4


static func build(summary: CareerSummary, accent: Color) -> VBoxContainer:
	var rows: VBoxContainer = OsStyle.column(10)
	rows.name = "CareerCard"
	var caption: Label = OsStyle.label("VOTRE TITRE", OsStyle.SIZE_TINY, OsStyle.TEXT_FAINT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(caption)
	var title: Label = UiKit.label(summary.title.title, 30, accent, UiKit.FONT_BLACK)
	title.name = "CareerTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	var text: Label = OsStyle.label(summary.title.text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(text)
	var grid: GridContainer = GridContainer.new()
	grid.name = "CareerFacts"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for fact: Dictionary in summary.facts:
		grid.add_child(OsStyle.stat_tile(str(fact.get("caption", "")), str(fact.get("value", ""))))
	rows.add_child(grid)
	return rows
