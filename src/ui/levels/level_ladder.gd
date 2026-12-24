class_name LevelLadder
extends RefCounted
## Les niveaux de l'entreprise dans l'appli Objectifs : le niveau en cours avec
## sa barre d'expérience, puis chaque niveau avec ce qu'il débloque (atteint,
## en cours ou à venir) et comment gagner de l'expérience.

const ICON_SIDE: float = 30.0


static func build(company: Company) -> VBoxContainer:
	var box: VBoxContainer = OsStyle.column(10)
	box.name = "Levels"
	var catalog: LevelCatalog = company.data.levels
	var current: int = CompanyLevel.level(company)
	box.add_child(_current_card(company, catalog, current))
	var list: PanelContainer = OsStyle.card()
	list.name = "Ladder"
	var rows: VBoxContainer = OsStyle.column(4)
	list.add_child(rows)
	for def: LevelDef in catalog.all():
		rows.add_child(_level_line(def, current))
	box.add_child(list)
	return box


static func earn_text(catalog: LevelCatalog) -> String:
	var xp: Dictionary[StringName, int] = catalog.xp
	return "Gagner de l'XP : contrat signé +%d, contrat terminé +%d, objectif atteint +%d et plus, trophée +%d, défi réussi +%d, chaque journée +%d." % [
		xp[&"contract_signed"], xp[&"contract_completed"], xp[&"goal_base"], xp[&"achievement"],
		xp[&"challenge_won"], xp[&"day_played"]]


static func _current_card(company: Company, catalog: LevelCatalog, current: int) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(UiKit.CYAN)
	card.name = "CurrentLevel"
	var line: HBoxContainer = OsStyle.row(20)
	card.add_child(line)
	var step: Vector2i = CompanyLevel.progress(company)
	var ratio: float = 1.0 if step.y == 0 else float(step.x) / float(step.y)
	line.add_child(OsRing.create(ratio, "%d" % current, "NIVEAU", UiKit.CYAN, 110))
	var texts: VBoxContainer = OsStyle.column(6)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(texts)
	var title: Label = OsStyle.label(catalog.at(current).title, OsStyle.SIZE_TITLE + 2, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BLACK)
	texts.add_child(title)
	var points: String = "Niveau maximum." if step.y == 0 else "%d / %d XP vers le niveau %d." % [step.x, step.y, current + 1]
	texts.add_child(OsStyle.label(points, OsStyle.SIZE_BODY, UiKit.CYAN, true))
	texts.add_child(OsStyle.label(LevelUpCard.next_text(catalog, current), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	texts.add_child(OsStyle.label(earn_text(catalog), OsStyle.SIZE_TINY, OsStyle.TEXT_FAINT, true))
	return card


static func _level_line(def: LevelDef, current: int) -> HBoxContainer:
	var reached: bool = def.number <= current
	var line: HBoxContainer = OsStyle.row(12)
	line.name = "Level_%d" % def.number
	line.custom_minimum_size = Vector2(0, 40)
	var number: Label = OsStyle.label("%d" % def.number, OsStyle.SIZE_TITLE, UiKit.CYAN if reached else OsStyle.TEXT_FAINT)
	number.add_theme_font_override("font", UiKit.FONT_BLACK)
	number.custom_minimum_size = Vector2(34, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(number)
	var texts: VBoxContainer = OsStyle.column(0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(texts)
	var title: Label = OsStyle.label(def.title, OsStyle.SIZE_BODY, OsStyle.TEXT if reached else OsStyle.TEXT_MUTED, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	texts.add_child(title)
	var detail: String = LevelFeatures.names(def.unlocks) if not def.unlocks.is_empty() else def.text
	texts.add_child(OsStyle.label(detail, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT if not reached else OsStyle.TEXT_MUTED, true))
	for feature: StringName in def.unlocks:
		var icon: OsIcon = LevelFeatures.icon(feature, ICON_SIDE)
		icon.modulate = Color.WHITE if reached else Color(1, 1, 1, 0.35)
		line.add_child(icon)
	if def.number == current:
		line.add_child(UiKit.pill("vous êtes ici", UiKit.CYAN, OsStyle.SIZE_TINY))
	elif reached:
		line.add_child(UiKit.pill("✓", OsStyle.SUCCESS, OsStyle.SIZE_TINY))
	else:
		line.add_child(UiKit.pill("%d XP" % def.xp, Color(0.5, 0.52, 0.66), OsStyle.SIZE_TINY))
	return line
