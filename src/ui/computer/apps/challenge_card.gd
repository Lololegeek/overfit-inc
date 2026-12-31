class_name ChallengeCard
extends RefCounted
## Carte « Défi de la semaine » de l'appli Objectifs : médaillon selon le sujet
## du défi, jauge de progression, frise des 7 jours et prime.

## Médaillon (identifiant d'appli d'`OsGlyphs`) selon le compteur du défi.
const GLYPHS: Dictionary[StringName, StringName] = {
	&"contracts_completed": &"client_hub", &"contracts_signed": &"client_hub",
	&"outages": &"gpu_manager", &"feed_posts": &"pioupiou", &"cash_eur": &"bank",
	&"reputation": &"leaderboard", &"street_purchases": &"cloud_shop", &"hype": &"pitchr",
	&"parties": &"linkedout", &"servers_built": &"matos", &"staff_hired": &"linkedout",
	&"megaprojects": &"folies", &"tower_floors": &"gratte_cloud", &"agencies": &"robofab", &"sites": &"matos", &"trained_models": &"lab",
	&"rentals": &"cloud_shop", &"robots_built": &"robofab", &"robots_lost": &"robofab",
	&"agent_incidents": &"agentops", &"assistant_users": &"persona",
	&"gadgets_sold": &"bidule", &"gadget_designs": &"bidule",
}


static func build(company: Company, catalog: ChallengeCatalog, today: int) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(OsStyle.WARNING)
	card.name = "WeeklyChallenge"
	var line: HBoxContainer = OsStyle.row(16)
	card.add_child(line)
	var challenges: WeeklyChallenges = company.challenges
	var def: ChallengeDef = catalog.find(challenges.current)
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if def == null or today < challenges.start_day:
		line.add_child(OsGlyphBadge.create(&"goals", OsStyle.WARNING, 58, false))
		line.add_child(rows)
		rows.add_child(OsStyle.label("Défi de la semaine", OsStyle.SIZE_TITLE, OsStyle.WARNING))
		rows.add_child(OsStyle.label("Le prochain défi arrive bientôt. Profitez-en pour respirer (ou pour réparer le serveur).", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		return card
	var tint: Color = OsStyle.SUCCESS if challenges.done else OsStyle.WARNING
	line.add_child(OsGlyphBadge.create(GLYPHS.get(def.condition.type, &"goals"), tint, 58))
	line.add_child(rows)
	var days_left: int = challenges.last_day() - today + 1
	rows.add_child(OsStyle.label("DÉFI DE LA SEMAINE · %s" % ("RÉUSSI" if challenges.done else "RESTE " + _days(days_left).to_upper()),
			OsStyle.SIZE_TINY, tint))
	rows.add_child(OsStyle.label(def.title, OsStyle.SIZE_TITLE, OsStyle.TEXT, true))
	rows.add_child(OsStyle.label(def.text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(MeterBar.create(_ratio(def, company, challenges), tint, 10))
	var state: String
	if challenges.done:
		state = "Réussi ! Prime versée. Prochain défi dans %s." % _days(days_left)
	else:
		state = challenges.progress_text(def, company)
	var bottom: HBoxContainer = OsStyle.row(10)
	rows.add_child(bottom)
	var progress: Label = OsStyle.label(state, OsStyle.SIZE_SMALL, OsStyle.SUCCESS if challenges.done else OsStyle.ACCENT, true)
	progress.name = "ChallengeProgress"
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(progress)
	var week: WeekStrip = WeekStrip.create(ChallengeCatalog.WEEK_DAYS, today - challenges.start_day, tint)
	week.name = "ChallengeWeek"
	bottom.add_child(week)
	rows.add_child(OsStyle.label("Prime : %s et un peu de hype · défis réussis : %d" % [
			Money.format(WeeklyChallenges.reward_cents(def, company)), challenges.completed], OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	return card


## Part de la jauge : la hausse vers le seuil, ou ce qui reste de marge pour un défi « au maximum ».
static func _ratio(def: ChallengeDef, company: Company, challenges: WeeklyChallenges) -> float:
	if challenges.done:
		return 1.0
	var value: float = challenges.progress(def, company)
	if def.mode == ChallengeDef.CAP:
		return 1.0 - clampf(value / maxf(challenges.target + 1.0, 1.0), 0.0, 1.0)
	return clampf(value / maxf(challenges.target, 0.001), 0.0, 1.0)


static func _days(count: int) -> String:
	return "%d jour%s" % [maxi(1, count), "s" if count > 1 else ""]
