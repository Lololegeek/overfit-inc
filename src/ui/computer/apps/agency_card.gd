class_name AgencyCard
extends RefCounted
## Carte d'une agence de robots dans RoboFab : la ville, ce qu'elle change, son
## loyer, et le bouton pour ouvrir ou fermer.

const COLOR: Color = Color(0.45, 0.82, 0.78)


static func create(session: GameSession, agency: AgencyDef, on_message: Callable) -> PanelContainer:
	var company: Company = session.company
	var agencies: RobotAgencies = company.robots.agencies
	var opened: bool = agencies.is_open(agency.id)
	var locked: bool = agency.min_tier > company.tier.index
	var card: PanelContainer = OsStyle.accent_card(OsStyle.WARNING if opened else COLOR)
	card.name = "Agency_%s" % agency.id
	card.custom_minimum_size = Vector2(300, 0)
	card.modulate = Color(1, 1, 1, 0.62) if locked and not opened else Color.WHITE
	var rows: VBoxContainer = OsStyle.column(7)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	var title: Label = OsStyle.label(agency.name, OsStyle.SIZE_BODY + 1)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	header.add_child(title)
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("loyer %s / jour" % Money.format(agency.rent_cents), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	rows.add_child(header)
	rows.add_child(OsStyle.label(agency.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(EffectPills.flow(agency.effects, true))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.label("Ouverte" if opened else Money.format(agency.price_cents), OsStyle.SIZE_BODY, OsStyle.WARNING))
	footer.add_child(OsStyle.spacer())
	footer.add_child(_close_button(session, agency, on_message) if opened else _open_button(session, agency, locked, on_message))
	rows.add_child(footer)
	return card


static func _open_button(session: GameSession, agency: AgencyDef, locked: bool, on_message: Callable) -> Button:
	var error: String = session.company.robots.agencies.blocker(session.company, agency.id)
	var button: Button = OsStyle.button("Palier « %s »" % session.data.tiers.at(agency.min_tier).name if locked else "Ouvrir", error.is_empty(), COLOR)
	button.name = "OpenAgency_%s" % agency.id
	button.disabled = locked
	button.tooltip_text = error
	button.pressed.connect(func() -> void:
		var refused: String = session.open_agency(agency.id)
		on_message.call(refused if not refused.is_empty() else agency.open_line, not refused.is_empty()))
	return button


static func _close_button(session: GameSession, agency: AgencyDef, on_message: Callable) -> Button:
	var button: Button = OsStyle.button("Fermer (+%s)" % Money.format(roundi(agency.price_cents * RobotAgencies.CLOSE_SHARE)))
	button.name = "CloseAgency_%s" % agency.id
	button.pressed.connect(func() -> void:
		var refused: String = session.close_agency(agency.id)
		on_message.call(refused if not refused.is_empty() else "L'agence de %s ferme. Les robots rentrent en covoiturage." % agency.name,
				not refused.is_empty()))
	return button
