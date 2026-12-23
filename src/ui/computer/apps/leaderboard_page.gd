class_name LeaderboardPage
extends OsAppPage
## Page Classements : le classement composite ou celui d'un bench, les
## concurrents et leurs dernières annonces.

const COMPOSITE: StringName = &""

var _bench_id: StringName = COMPOSITE


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var market: Market = company.market
	var day: int = _session.time.clock.day()
	var left: int = market.season.days_left(day)
	var best: int = GoalCondition.best_bench_rank(company)
	var tiles: Array[Control] = [
		OsStyle.stat_tile("saison", str(market.season.number(day)), OsStyle.WARNING),
		OsStyle.stat_tile("jours restants", str(left)),
		OsStyle.stat_tile("meilleur rang", ("%de" % best) if best > 0 else "—", OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.LEADERBOARD, "Le seul endroit où « overfit » est un compliment.", tiles))
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label("Saison %d · palmarès dans %d jour%s" % [market.season.number(day), left,
			"s" if left > 1 else ""], OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(_bench_picker())
	add_child(header)
	add_child(_ranking_card(company))
	add_child(OsStyle.section("Les concurrents"))
	var rivals: HFlowContainer = HFlowContainer.new()
	rivals.add_theme_constant_override("h_separation", 10)
	rivals.add_theme_constant_override("v_separation", 10)
	for npc: NpcCompany in market.rivals:
		rivals.add_child(_rival_card(npc))
	add_child(rivals)
	add_child(_news_card(market))


func _bench_picker() -> OptionButton:
	var picker: OptionButton = OsStyle.option_button()
	picker.name = "BenchPicker"
	picker.add_item("Composite (tous les benchs)")
	picker.set_item_metadata(0, COMPOSITE)
	for bench: BenchDef in _session.data.benches.all():
		picker.add_item(bench.name)
		picker.set_item_metadata(picker.item_count - 1, bench.id)
		if bench.id == _bench_id:
			picker.select(picker.item_count - 1)
	picker.item_selected.connect(func(index: int) -> void:
		show_bench(picker.get_item_metadata(index) as StringName))
	return picker


## Affiche le classement d'un bench, ou le composite avec COMPOSITE.
func show_bench(bench_id: StringName) -> void:
	_bench_id = bench_id
	refresh.call_deferred()


func current_entries() -> Array[LeaderboardEntry]:
	var market: Market = _session.company.market
	if _bench_id == COMPOSITE:
		return CompositeRanking.compute(market.rivals, _session.company, _session.data)
	return Leaderboard.for_bench(_session.data.benches.find(_bench_id), market.rivals, _session.company, _session.data)


func _ranking_card(company: Company) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Ranking"
	card.add_theme_stylebox_override("panel", OsStyle.panel(Color(0.08, 0.07, 0.15, 0.9), Color(1, 1, 1, 0.1), 18))
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var title: String = "Classement composite"
	if _bench_id != COMPOSITE:
		var bench: BenchDef = _session.data.benches.find(_bench_id)
		title = bench.name
		rows.add_child(OsStyle.label(title, OsStyle.SIZE_TITLE))
		rows.add_child(OsStyle.label(bench.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	else:
		rows.add_child(OsStyle.label(title, OsStyle.SIZE_TITLE))
		rows.add_child(OsStyle.label("Moyenne de tous les benchs. Le podium de fin de saison rapporte de la réputation.",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	var entries: Array[LeaderboardEntry] = current_entries()
	rows.add_child(LeaderboardPodium.build(entries))
	var top_score: float = entries[0].score if not entries.is_empty() else 1.0
	for i: int in entries.size():
		rows.add_child(_entry_row(i + 1, entries[i], top_score))
	if Leaderboard.player_rank(entries) == 0:
		rows.add_child(OsStyle.label("Vous n'êtes pas classé : chargez un modèle dans GPU Manager pour entrer dans la course.",
				OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	if not company.market.hall_of_fame.is_empty():
		rows.add_child(OsStyle.label("Palmarès", OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED))
		for line: String in company.market.hall_of_fame:
			rows.add_child(OsStyle.label(line, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return card


func _entry_row(rank: int, entry: LeaderboardEntry, top_score: float) -> PanelContainer:
	var holder: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = OsStyle.panel(Color(OsStyle.ACCENT, 0.16) if entry.is_player else Color(1, 1, 1, 0.025),
			Color(OsStyle.ACCENT, 0.6) if entry.is_player else Color(0, 0, 0, 0), 6)
	box.content_margin_left = 10
	box.content_margin_right = 12
	holder.add_theme_stylebox_override("panel", box)
	var row: HBoxContainer = OsStyle.row(10)
	holder.add_child(row)
	var color: Color = OsStyle.ACCENT.lightened(0.35) if entry.is_player else OsStyle.TEXT
	var medal_color: Color = LeaderboardPodium.STEP_COLORS[rank - 1] if rank <= 3 else OsStyle.TEXT_MUTED
	var medal: Label = OsStyle.label("#%d" % rank, OsStyle.SIZE_BODY, medal_color)
	medal.add_theme_font_override("font", UiKit.FONT_BLACK)
	medal.custom_minimum_size = Vector2(44, 0)
	row.add_child(medal)
	row.add_child(OsAvatar.create(entry.company_name, 32, OsStyle.ACCENT if entry.is_player else Color(0, 0, 0, 0)))
	var names: VBoxContainer = OsStyle.column(0)
	names.custom_minimum_size = Vector2(230, 0)
	var who: Label = OsStyle.label(entry.company_name + ("  (vous)" if entry.is_player else ""), OsStyle.SIZE_BODY, color)
	who.add_theme_font_override("font", UiKit.FONT_BOLD)
	names.add_child(who)
	names.add_child(OsStyle.label(entry.model_name, OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED))
	row.add_child(names)
	var bar: MeterBar = MeterBar.create(entry.score / maxf(top_score, 0.001), OsStyle.ACCENT if entry.is_player else medal_color.darkened(0.1), 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var score: Label = OsStyle.label("%.1f" % entry.score, OsStyle.SIZE_BODY, color)
	score.add_theme_font_override("font", UiKit.FONT_BOLD)
	score.custom_minimum_size = Vector2(52, 0)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(score)
	return holder


func _rival_card(npc: NpcCompany) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Rival_%s" % npc.def.id
	card.custom_minimum_size = Vector2(300, 0)
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row(10)
	header.add_child(OsAvatar.create(npc.def.name, 44))
	var names: VBoxContainer = OsStyle.column(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = OsStyle.label(npc.def.name, OsStyle.SIZE_BODY, OsStyle.TEXT)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	names.add_child(title)
	names.add_child(OsStyle.label("Dernier modèle : %s" % npc.latest().name, OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED, true))
	header.add_child(names)
	rows.add_child(header)
	rows.add_child(OsStyle.label(npc.def.tagline, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(OsStyle.label(npc.def.personality, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	return card


func _news_card(market: Market) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "News"
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	rows.add_child(OsStyle.label("Actualités du secteur", OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED))
	if market.news.is_empty():
		rows.add_child(OsStyle.label("Calme plat. Les labos préparent leurs slides.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	for line: String in market.news:
		rows.add_child(OsStyle.label(line, OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	return card
