class_name MegaprojectsPage
extends OsAppPage
## Page Folies : les mégaprojets de fin de partie, des dépenses énormes aux
## effets permanents (centrale de jardin, satellites, datacenter sur la Lune).

const COLOR: Color = Color(0.98, 0.42, 0.36)
const EFFECT_NAMES: Dictionary[StringName, String] = {
	&"pay": "paie des contrats",
	&"offers": "offres",
	&"electricity": "électricité",
	&"outage": "pannes",
	&"lab_speed": "vitesse du labo",
	&"reputation": "réputation",
	&"hype": "hype",
}


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: MegaprojectSettings = _session.data.megaprojects
	var tiles: Array[Control] = [
		OsStyle.stat_tile("folies", "%d / %d" % [company.megaprojects.owned.size(), settings.projects.size()], COLOR),
		OsStyle.stat_tile("trésorerie", Money.format(company.ledger.balance_cents()), OsStyle.WARNING),
	]
	add_child(OsStyle.hero("Folies", "Vous avez trop d'argent ? Nous avons des idées. Toutes mauvaises, toutes permanentes.", COLOR, tiles))
	for project: MegaprojectDef in settings.projects:
		add_child(_project_card(project))


static func describe(project: MegaprojectDef) -> String:
	var parts: PackedStringArray = []
	for effect: StringName in project.effects:
		var value: float = project.effects[effect]
		var label: String = EFFECT_NAMES.get(effect, String(effect))
		if MegaprojectDef.MULTIPLIERS.has(effect):
			parts.append("%s %+.0f %%" % [label, (value - 1.0) * 100.0])
		else:
			parts.append("%s %+.1f" % [label, value] if effect == &"reputation" else "%s %+.0f" % [label, value])
	return " · ".join(parts)


func _project_card(project: MegaprojectDef) -> PanelContainer:
	var company: Company = _session.company
	var owned: bool = company.megaprojects.owns(project.id)
	var card: PanelContainer = OsStyle.accent_card(COLOR) if owned else OsStyle.card()
	card.name = "Megaproject_%s" % project.id
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(project.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label(Money.format(project.price_cents), OsStyle.SIZE_SMALL, OsStyle.WARNING))
	rows.add_child(header)
	rows.add_child(OsStyle.label(project.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(OsStyle.label(describe(project), OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	if owned:
		footer.add_child(OsStyle.label("À vous, pour toujours", OsStyle.SIZE_SMALL, COLOR))
	else:
		var locked: bool = project.min_tier > company.tier.index
		var buy: Button = OsStyle.button("Palier « %s » requis" % _session.data.tiers.at(project.min_tier).name if locked else "Acheter", not locked)
		buy.name = "Buy_%s" % project.id
		buy.disabled = locked
		buy.pressed.connect(func() -> void:
			var error: String = _session.buy_megaproject(project.id)
			var line: String = project.buy_lines[0] if not project.buy_lines.is_empty() else "C'est fait."
			message.emit(error if not error.is_empty() else line, not error.is_empty()))
		footer.add_child(buy)
	rows.add_child(footer)
	return card
