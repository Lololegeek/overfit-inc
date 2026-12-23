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
	add_child(OsStyle.app_hero(OsApps.FOLIES, "Vous avez trop d'argent ? Nous avons des idées. Toutes mauvaises, toutes permanentes.", tiles))
	add_child(OsStyle.section("Le catalogue des folies"))
	var gallery: HFlowContainer = HFlowContainer.new()
	gallery.name = "Gallery"
	gallery.add_theme_constant_override("h_separation", 12)
	gallery.add_theme_constant_override("v_separation", 12)
	for project: MegaprojectDef in settings.projects:
		gallery.add_child(_project_card(project))
	add_child(gallery)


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
	var locked: bool = project.min_tier > company.tier.index
	var card: PanelContainer = PanelContainer.new()
	card.name = "Megaproject_%s" % project.id
	card.custom_minimum_size = Vector2(300, 0)
	var edge: Color = OsStyle.WARNING if owned else (Color(1, 1, 1, 0.1) if locked else Color(COLOR, 0.45))
	var box: StyleBoxFlat = OsStyle.panel(Color(COLOR, 0.08) if owned else Color(0.08, 0.07, 0.14, 0.92), edge, 16)
	box.set_corner_radius_all(16)
	box.border_width_top = 3
	if owned:
		box.shadow_color = Color(OsStyle.WARNING, 0.25)
		box.shadow_size = 12
	card.add_theme_stylebox_override("panel", box)
	card.modulate = Color(1, 1, 1, 0.62) if locked and not owned else Color(1, 1, 1)
	var rows: VBoxContainer = OsStyle.column(8)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row(12)
	header.add_child(OsGlyphBadge.create(&"folies", OsStyle.WARNING if owned else COLOR, 52, not locked or owned))
	var title: Label = OsStyle.label(project.name, OsStyle.SIZE_BODY + 1, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	rows.add_child(header)
	var price: Label = OsStyle.label(Money.format(project.price_cents), OsStyle.SIZE_TITLE + 4, OsStyle.WARNING)
	price.add_theme_font_override("font", UiKit.FONT_BLACK)
	rows.add_child(price)
	rows.add_child(OsStyle.label(project.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(OsStyle.label(describe(project), OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
	if not owned and not locked:
		var cash: int = company.ledger.balance_cents()
		rows.add_child(OsMeter.create("Votre trésorerie", "%d %%" % mini(999, roundi(100.0 * float(cash) / float(maxi(project.price_cents, 1)))),
				float(cash) / float(maxi(project.price_cents, 1)), OsStyle.SUCCESS))
	if owned:
		var badge: PanelContainer = UiKit.pill("★ À vous, pour toujours", OsStyle.WARNING, OsStyle.SIZE_SMALL)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		rows.add_child(badge)
	else:
		var buy: Button = OsStyle.button("Palier « %s » requis" % _session.data.tiers.at(project.min_tier).name if locked else "Acheter", not locked, COLOR)
		buy.name = "Buy_%s" % project.id
		buy.disabled = locked
		buy.pressed.connect(func() -> void:
			var error: String = _session.buy_megaproject(project.id)
			var line: String = project.buy_lines[0] if not project.buy_lines.is_empty() else "C'est fait."
			message.emit(error if not error.is_empty() else line, not error.is_empty()))
		rows.add_child(buy)
	return card
