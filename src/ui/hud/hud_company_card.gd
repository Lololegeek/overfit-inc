class_name HudCompanyCard
extends PanelContainer
## Carte de l'entreprise en haut à gauche du HUD : logo, palier, réputation,
## mails non lus, objectif en cours de la campagne et défi de la semaine.

var _tier_pill: PanelContainer
var _mail_pill: PanelContainer
var _reputation_bar: ProgressBar
var _reputation_label: Label
var _goal_box: VBoxContainer
var _goal_title: Label
var _goal_progress: Label
var _challenge: Label


func _init() -> void:
	name = "CompanyCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.glass(16, 14))
	custom_minimum_size = Vector2(300, 0)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	add_child(rows)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	rows.add_child(head)
	var emblem: TextureRect = TextureRect.new()
	emblem.texture = UiKit.LOGO_EMBLEM
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(38, 38)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(emblem)
	var names: VBoxContainer = VBoxContainer.new()
	names.add_theme_constant_override("separation", 2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UiKit.label("Overfit Inc.", 17, UiKit.TEXT, UiKit.FONT_BLACK))
	var pills: HBoxContainer = HBoxContainer.new()
	pills.add_theme_constant_override("separation", 6)
	names.add_child(pills)
	_tier_pill = UiKit.pill("Garage", UiKit.VIOLET, 11)
	_tier_pill.name = "TierPill"
	pills.add_child(_tier_pill)
	_mail_pill = UiKit.pill("", UiKit.PINK, 11)
	_mail_pill.name = "MailPill"
	_mail_pill.visible = false
	pills.add_child(_mail_pill)
	var reputation_row: HBoxContainer = HBoxContainer.new()
	reputation_row.add_theme_constant_override("separation", 8)
	rows.add_child(reputation_row)
	reputation_row.add_child(UiKit.label("Réputation", 12, UiKit.TEXT_MUTED, UiKit.FONT_BOLD))
	_reputation_bar = UiKit.progress_bar(6, UiKit.GOLD)
	_reputation_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reputation_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reputation_row.add_child(_reputation_bar)
	_reputation_label = UiKit.label("0", 12, UiKit.GOLD, UiKit.FONT_BOLD)
	_reputation_label.name = "ReputationLabel"
	_reputation_label.custom_minimum_size = Vector2(28, 0)
	_reputation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reputation_row.add_child(_reputation_label)
	_goal_box = VBoxContainer.new()
	_goal_box.name = "Goal"
	_goal_box.add_theme_constant_override("separation", 2)
	rows.add_child(_goal_box)
	_goal_box.add_child(UiKit.label("OBJECTIF", 10, UiKit.CYAN, UiKit.FONT_BOLD))
	_goal_title = UiKit.label("", 14, UiKit.TEXT, UiKit.FONT_BOLD)
	_goal_title.name = "GoalTitle"
	_goal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_title.custom_minimum_size = Vector2(270, 0)
	_goal_box.add_child(_goal_title)
	_goal_progress = UiKit.label("", 12, UiKit.TEXT_MUTED)
	_goal_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_progress.custom_minimum_size = Vector2(270, 0)
	_goal_box.add_child(_goal_progress)
	_challenge = UiKit.label("", 12, UiKit.GOLD, UiKit.FONT_BOLD)
	_challenge.name = "ChallengeLine"
	_challenge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_challenge.custom_minimum_size = Vector2(270, 0)
	_challenge.visible = false
	rows.add_child(_challenge)


func show_company(company: Company) -> void:
	var tier: TierDef = company.tier.current(company.data.tiers)
	(_tier_pill.get_node("Text") as Label).text = tier.name if tier != null else ""
	var unread: int = company.mailbox.unread_count()
	_mail_pill.visible = unread > 0
	(_mail_pill.get_node("Text") as Label).text = "✉ %d" % unread
	var reputation: float = company.reputation.value()
	_reputation_bar.value = clampf(reputation / 100.0, 0.0, 1.0)
	_reputation_label.text = "%d" % roundi(reputation)
	_show_goal(company)
	_show_challenge(company)


func goal_text() -> String:
	return _goal_title.text


func challenge_text() -> String:
	return _challenge.text if _challenge.visible else ""


func _show_challenge(company: Company) -> void:
	var challenges: WeeklyChallenges = company.challenges
	var def: ChallengeDef = company.data.challenges.find(challenges.current) if challenges != null else null
	_challenge.visible = def != null and not company.sandbox
	if not _challenge.visible:
		return
	var state: String = "réussi ✓" if challenges.done else challenges.progress_text(def, company)
	_challenge.text = "DÉFI · %s · %s" % [def.title, state]


func _show_goal(company: Company) -> void:
	if company.sandbox:
		_goal_title.text = "Mode Sandbox : tout est permis"
		_goal_progress.text = "Aucun objectif, aucune faillite."
		return
	var catalog: GoalCatalog = company.data.goals
	var goal: GoalDef = company.goals.current(catalog)
	if goal == null:
		_goal_title.text = "Numéro 1 mondial. Et maintenant ?"
		_goal_progress.text = "Campagne terminée : %d / %d" % [catalog.size(), catalog.size()]
		return
	_goal_title.text = goal.title
	_goal_progress.text = "Étape %d sur %d · %s" % [company.goals.completed + 1, catalog.size(), goal.condition.progress_text(company)]
