class_name GoalsPage
extends OsAppPage
## Page Objectifs : l'objectif en cours (avec sa progression et sa récompense),
## puis la campagne complète, du garage au numéro 1 mondial, et les trophées.


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var catalog: GoalCatalog = _session.data.goals
	if company.sandbox:
		var card: PanelContainer = OsStyle.card()
		card.name = "Sandbox"
		var rows: VBoxContainer = OsStyle.column(6)
		card.add_child(rows)
		rows.add_child(OsStyle.label("Mode Sandbox", OsStyle.SIZE_TITLE, OsStyle.ACCENT))
		rows.add_child(OsStyle.label("Pas d'objectifs ici : l'argent ne compte plus, la seule limite est votre imagination (et la mémoire des GPU).", OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED, true))
		add_child(card)
		return
	var goal: GoalDef = company.goals.current(catalog)
	var trophies: AchievementCatalog = _session.data.achievements
	var tiles: Array[Control] = [
		OsStyle.stat_tile("objectifs", "%d / %d" % [company.goals.completed, catalog.size()], OsStyle.WARNING),
		OsStyle.stat_tile("trophées", "%d / %d" % [company.achievements.unlocked.size(), trophies.size()], OsStyle.ACCENT),
	]
	add_child(OsStyle.app_hero(OsApps.GOALS, "Du garage au numéro 1 mondial. Une étape à la fois, un café à la fois.", tiles))
	add_child(_current_card(goal, company))
	add_child(ChallengeCard.build(company, _session.data.challenges, _session.time.clock.day()))
	var list: PanelContainer = OsStyle.card()
	list.name = "Campaign"
	var rows: VBoxContainer = OsStyle.column(4)
	list.add_child(rows)
	var goals: Array[GoalDef] = catalog.all()
	for i: int in goals.size():
		rows.add_child(_goal_line(i, goals[i], company))
	add_child(list)
	add_child(OsStyle.section("Trophées"))
	var shelf: PanelContainer = OsStyle.card()
	shelf.name = "Trophies"
	var shelf_rows: VBoxContainer = OsStyle.column(6)
	shelf.add_child(shelf_rows)
	for achievement: AchievementDef in trophies.all():
		shelf_rows.add_child(_trophy_line(achievement, company))
	add_child(shelf)


func _current_card(goal: GoalDef, company: Company) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Current"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	if goal == null:
		rows.add_child(OsStyle.label("Campagne terminée : Overfit Inc. est numéro 1 mondial.", OsStyle.SIZE_TITLE, OsStyle.SUCCESS, true))
		rows.add_child(OsStyle.label("Mode libre : continuez à grandir, ou essayez de rester premier saison après saison.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		return card
	rows.add_child(OsStyle.label("En cours : %s" % goal.title, OsStyle.SIZE_TITLE, OsStyle.ACCENT, true))
	rows.add_child(OsStyle.label(goal.description, OsStyle.SIZE_BODY, OsStyle.TEXT, true))
	var progress: Label = OsStyle.label(goal.condition.progress_text(company), OsStyle.SIZE_SMALL, OsStyle.WARNING, true)
	progress.name = "Progress"
	rows.add_child(progress)
	rows.add_child(OsStyle.label("Récompense : %s" % goal.reward_text(), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return card


func _goal_line(index: int, goal: GoalDef, company: Company) -> Label:
	var done: bool = company.goals.is_done(index)
	var is_current: bool = index == company.goals.completed
	var mark: String = "✓" if done else ("→" if is_current else "·")
	var color: Color = OsStyle.SUCCESS if done else (OsStyle.ACCENT if is_current else OsStyle.TEXT_FAINT)
	var line: Label = OsStyle.label("%s  %d. %s" % [mark, index + 1, goal.title], OsStyle.SIZE_SMALL, color, true)
	line.name = "Goal_%s" % goal.id
	return line


func _trophy_line(achievement: AchievementDef, company: Company) -> VBoxContainer:
	var unlocked: bool = company.achievements.is_unlocked(achievement.id)
	var hidden: bool = achievement.secret and not unlocked
	var box: VBoxContainer = OsStyle.column(2)
	box.name = "Trophy_%s" % achievement.id
	var title: String = "Trophée secret" if hidden else achievement.name
	box.add_child(OsStyle.label("%s  %s" % ["✓" if unlocked else "·", title], OsStyle.SIZE_BODY,
			OsStyle.WARNING if unlocked else OsStyle.TEXT_MUTED, true))
	var detail: String = "Continuez à jouer, il finira par se montrer." if hidden else achievement.description
	if unlocked:
		detail += " (jour %d)" % (company.achievements.unlocked[achievement.id] + 1)
	elif not hidden:
		detail += " · %s" % achievement.condition.progress_text(company)
	box.add_child(OsStyle.label(detail, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	return box
