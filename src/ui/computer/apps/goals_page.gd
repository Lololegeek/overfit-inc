class_name GoalsPage
extends OsAppPage
## Page Objectifs : l'objectif en cours (avec sa progression et sa récompense),
## les niveaux de l'entreprise et ce qu'ils débloquent, puis la campagne
## complète, du garage au numéro 1 mondial, et les trophées.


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
		OsStyle.stat_tile("niveau", "%d / %d" % [CompanyLevel.level(company), _session.data.levels.size()], UiKit.CYAN),
		OsStyle.stat_tile("objectifs", "%d / %d" % [company.goals.completed, catalog.size()], OsStyle.WARNING),
		OsStyle.stat_tile("trophées", "%d / %d" % [company.achievements.unlocked.size(), trophies.size()], OsStyle.ACCENT),
	]
	add_child(OsStyle.app_hero(OsApps.GOALS, "Du garage au numéro 1 mondial. Une étape à la fois, un café à la fois.", tiles))
	add_child(_current_card(goal, company))
	add_child(ChallengeCard.build(company, _session.data.challenges, _session.time.clock.day()))
	add_child(OsStyle.section("Niveaux et déblocages"))
	add_child(LevelLadder.build(company))
	add_child(OsStyle.section("La campagne"))
	var list: PanelContainer = OsStyle.card()
	list.name = "Campaign"
	var rows: VBoxContainer = OsStyle.column(0)
	list.add_child(rows)
	var goals: Array[GoalDef] = catalog.all()
	for i: int in goals.size():
		rows.add_child(_goal_line(i, goals[i], company))
	add_child(list)
	add_child(OsStyle.section("Trophées"))
	var shelf: HFlowContainer = HFlowContainer.new()
	shelf.name = "Trophies"
	shelf.add_theme_constant_override("h_separation", 10)
	shelf.add_theme_constant_override("v_separation", 10)
	var shelf_rows: HFlowContainer = shelf
	for achievement: AchievementDef in trophies.all():
		shelf_rows.add_child(_trophy_line(achievement, company))
	add_child(shelf)


func _current_card(goal: GoalDef, company: Company) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(OsStyle.ACCENT)
	card.name = "Current"
	var line: HBoxContainer = OsStyle.row(22)
	card.add_child(line)
	var total: int = _session.data.goals.size()
	line.add_child(OsRing.create(float(company.goals.completed) / float(maxi(total, 1)),
			"%d/%d" % [company.goals.completed, total], "CAMPAGNE", OsStyle.ACCENT, 130))
	var rows: VBoxContainer = OsStyle.column(8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(rows)
	if goal == null:
		rows.add_child(OsStyle.label("Campagne terminée : Overfit Inc. est numéro 1 mondial.", OsStyle.SIZE_TITLE, OsStyle.SUCCESS, true))
		rows.add_child(OsStyle.label("Mode libre : continuez à grandir, ou essayez de rester premier saison après saison.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		return card
	rows.add_child(OsStyle.label("OBJECTIF EN COURS · ÉTAPE %d" % (company.goals.completed + 1), OsStyle.SIZE_TINY, OsStyle.ACCENT.lightened(0.3)))
	var title: Label = OsStyle.label(goal.title, OsStyle.SIZE_TITLE + 3, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BLACK)
	rows.add_child(title)
	rows.add_child(OsStyle.label(goal.description, OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED, true))
	var meter: OsMeter = OsMeter.create("Progression", goal.condition.progress_text(company), _ratio(goal, company), OsStyle.WARNING)
	var progress: Label = meter.find_child("Value", true, false) as Label
	progress.name = "Progress"
	rows.add_child(meter)
	var reward: PanelContainer = UiKit.pill("Récompense : %s" % goal.reward_text(), OsStyle.SUCCESS, OsStyle.SIZE_SMALL)
	reward.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(reward)
	return card


## Avancée de 0 à 1 vers l'objectif. Pour un rang, plus on est près de la
## cible, plus la barre se remplit.
func _ratio(goal: GoalDef, company: Company) -> float:
	var condition: GoalCondition = goal.condition
	var current: float = condition.measure(company)
	if condition.is_ranking():
		return clampf(condition.value / current, 0.0, 1.0) if current >= 1.0 else 0.0
	return clampf(current / maxf(condition.value, 0.0001), 0.0, 1.0)


func _goal_line(index: int, goal: GoalDef, company: Company) -> HBoxContainer:
	var done: bool = company.goals.is_done(index)
	var is_current: bool = index == company.goals.completed
	var total: int = _session.data.goals.size()
	var state: StepDot.State = StepDot.State.DONE if done else (StepDot.State.CURRENT if is_current else StepDot.State.TODO)
	var line: HBoxContainer = OsStyle.row(12)
	line.custom_minimum_size = Vector2(0, 34 if not is_current else 44)
	line.add_child(StepDot.create(state, index == 0, index == total - 1))
	var color: Color = OsStyle.SUCCESS if done else (OsStyle.TEXT if is_current else OsStyle.TEXT_FAINT)
	var text: Label = OsStyle.label("%d. %s" % [index + 1, goal.title], OsStyle.SIZE_BODY if is_current else OsStyle.SIZE_SMALL, color, true)
	text.name = "Goal_%s" % goal.id
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_current:
		text.add_theme_font_override("font", UiKit.FONT_BOLD)
	line.add_child(text)
	if is_current:
		line.add_child(UiKit.pill("en cours", OsStyle.ACCENT, OsStyle.SIZE_TINY))
	return line


func _trophy_line(achievement: AchievementDef, company: Company) -> PanelContainer:
	var unlocked: bool = company.achievements.is_unlocked(achievement.id)
	var hidden: bool = achievement.secret and not unlocked
	var tile: PanelContainer = OsStyle.accent_card(OsStyle.WARNING) if unlocked else OsStyle.card()
	tile.name = "Trophy_%s" % achievement.id
	tile.custom_minimum_size = Vector2(250, 112)
	var line: HBoxContainer = OsStyle.row(12)
	tile.add_child(line)
	var medal: OsGlyphBadge = OsGlyphBadge.create(&"leaderboard" if unlocked else &"", OsStyle.WARNING if unlocked else Color(0.5, 0.5, 0.6), 46, unlocked, "?" if hidden else "·")
	line.add_child(medal)
	var box: VBoxContainer = OsStyle.column(2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(box)
	var title: String = "Trophée secret" if hidden else achievement.name
	var name_label: Label = OsStyle.label(title, OsStyle.SIZE_BODY, OsStyle.WARNING.lightened(0.2) if unlocked else OsStyle.TEXT_MUTED, true)
	name_label.add_theme_font_override("font", UiKit.FONT_BOLD)
	box.add_child(name_label)
	var detail: String = "Continuez à jouer, il finira par se montrer." if hidden else achievement.description
	if unlocked:
		detail += " (jour %d)" % (company.achievements.unlocked[achievement.id] + 1)
	elif not hidden:
		detail += " · %s" % achievement.condition.progress_text(company)
	box.add_child(OsStyle.label(detail, OsStyle.SIZE_TINY + 1, OsStyle.TEXT_FAINT, true))
	return tile
