class_name ChallengeCard
extends RefCounted
## Carte « Défi de la semaine » de l'appli Objectifs : le défi, sa
## progression, les jours restants et la prime.


static func build(company: Company, catalog: ChallengeCatalog, today: int) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(OsStyle.WARNING)
	card.name = "WeeklyChallenge"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var challenges: WeeklyChallenges = company.challenges
	var def: ChallengeDef = catalog.find(challenges.current)
	if def == null or today < challenges.start_day:
		rows.add_child(OsStyle.label("Défi de la semaine", OsStyle.SIZE_TITLE, OsStyle.WARNING))
		rows.add_child(OsStyle.label("Le prochain défi arrive bientôt. Profitez-en pour respirer (ou pour réparer le serveur).", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		return card
	rows.add_child(OsStyle.label("Défi de la semaine : %s" % def.title, OsStyle.SIZE_TITLE, OsStyle.WARNING, true))
	rows.add_child(OsStyle.label(def.text, OsStyle.SIZE_BODY, OsStyle.TEXT, true))
	var state: String
	if challenges.done:
		state = "Réussi ! Prime versée. Prochain défi dans %s." % _days(challenges.last_day() - today + 1)
	else:
		state = "%s · reste %s" % [challenges.progress_text(def, company), _days(challenges.last_day() - today + 1)]
	var progress: Label = OsStyle.label(state, OsStyle.SIZE_SMALL, OsStyle.SUCCESS if challenges.done else OsStyle.ACCENT, true)
	progress.name = "ChallengeProgress"
	rows.add_child(progress)
	rows.add_child(OsStyle.label("Prime : %s · défis réussis : %d" % [Money.format(WeeklyChallenges.reward_cents(def, company)), challenges.completed],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return card


static func _days(count: int) -> String:
	return "%d jour%s" % [maxi(1, count), "s" if count > 1 else ""]
