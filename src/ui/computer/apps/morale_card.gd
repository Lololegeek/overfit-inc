class_name MoraleCard
extends RefCounted
## Carte « Moral de l'équipe » de LinkedOut : jauge, effet sur le rendement
## et bouton de fête d'équipe.


static func mood_color(morale: TeamMorale, settings: MoraleSettings) -> Color:
	if morale.is_low(settings):
		return OsStyle.DANGER
	if morale.value < settings.target:
		return OsStyle.WARNING
	return OsStyle.SUCCESS


## La carte, ou null si l'équipe est vide ou si le moral n'existe pas.
static func build(session: GameSession, on_message: Callable) -> PanelContainer:
	var company: Company = session.company
	var settings: MoraleSettings = session.data.staff.morale
	if settings == null or company.staff.employees.is_empty():
		return null
	var morale: TeamMorale = company.staff.morale
	var color: Color = mood_color(morale, settings)
	var card: PanelContainer = OsStyle.accent_card(color)
	card.name = "MoraleCard"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label("Moral : %s" % morale.mood(), OsStyle.SIZE_BODY, color))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("%d / 100" % roundi(morale.value), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	rows.add_child(header)
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "MoraleBar"
	bar.max_value = TeamMorale.MAX_VALUE
	bar.value = morale.value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.modulate = color
	rows.add_child(bar)
	var productivity: float = company.staff.productivity(session.data.staff)
	rows.add_child(OsStyle.label("Rendement de l'équipe : %+.0f %%. Les pannes et les licenciements le font baisser." % ((productivity - 1.0) * 100.0),
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	if morale.is_low(settings):
		rows.add_child(OsStyle.label("Ça sent la démission. Quelqu'un regarde les offres de ClosedMind sur son deuxième écran.",
				OsStyle.SIZE_SMALL, OsStyle.DANGER, true))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	var blocker: String = morale.party_blocker(settings, company.staff.size(), session.time.clock.day())
	var party: Button = OsStyle.button("Fête d'équipe (%s)" % Money.format(company.party_cost_cents()), blocker.is_empty())
	party.name = "ThrowParty"
	party.disabled = not blocker.is_empty()
	party.tooltip_text = blocker if not blocker.is_empty() else "+%d de moral. Pizzas, karaoké, un GPU en piñata." % roundi(settings.party_gain)
	party.pressed.connect(func() -> void:
		var error: String = session.throw_party()
		on_message.call(error if not error.is_empty() else "Fête d'équipe ! Quelqu'un a chanté « Attention is all you need » au karaoké. Le moral remonte.",
				not error.is_empty()))
	footer.add_child(party)
	rows.add_child(footer)
	return card
