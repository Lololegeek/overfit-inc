class_name InfraPage
extends OsAppPage
## Page Matos : les lieux possédés et leurs serveurs, le chemin de
## l'établi, puis les lieux à acheter, du garage au datacenter au bord du lac.

const COLOR: Color = Color(0.98, 0.56, 0.3)


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var servers: int = company.bought_servers().size()
	var tiles: Array[Control] = [
		OsStyle.stat_tile("serveurs à vous", str(servers), COLOR),
		OsStyle.stat_tile("lieux", str(company.infra.sites.size())),
	]
	add_child(OsStyle.app_hero(OsApps.MATOS, "Votre matériel, vos lieux, vos factures d'électricité. Plus de loyer, plus de pigeon.", tiles))
	add_child(OsStyle.section("Mes lieux"))
	for site_id: StringName in company.infra.sites:
		add_child(_site_card(_session.data.infra.find_site(site_id)))
	add_child(OsStyle.section("Monter un serveur"))
	add_child(_workshop())
	var for_sale: Array[SiteDef] = []
	for site: SiteDef in _session.data.infra.sites:
		if not company.infra.owns(site.id):
			for_sale.append(site)
	if not for_sale.is_empty():
		add_child(OsStyle.section("Lieux à vendre"))
		for site: SiteDef in for_sale:
			add_child(_sale_card(site))


func _site_card(site: SiteDef) -> PanelContainer:
	var company: Company = _session.company
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Site_%s" % site.id
	var line: HBoxContainer = OsStyle.row(18)
	card.add_child(line)
	var serving: int = 0
	var idle: int = 0
	for deployment: Deployment in company.owned_servers():
		if deployment.site_id == site.id:
			if deployment.is_serving():
				serving += 1
			else:
				idle += 1
	line.add_child(RackArt.create(site.slots, serving, idle, COLOR, 96))
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var header: HBoxContainer = OsStyle.row(10)
	var title: Label = OsStyle.label(site.name, OsStyle.SIZE_TITLE + 2, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BLACK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var pue: PanelContainer = UiKit.pill("PUE %.2f%s" % [site.pue, (" · %s / jour" % Money.format(site.upkeep_cents_per_day)) if site.upkeep_cents_per_day > 0 else ""], COLOR, OsStyle.SIZE_TINY)
	pue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(pue)
	rows.add_child(header)
	rows.add_child(OsMeter.create("Places occupées", "%d / %d places" % [company.site_used(site.id), site.slots],
			float(company.site_used(site.id)) / float(site.slots), COLOR, 0.0, 1.0))
	rows.add_child(OsStyle.label(site.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	for deployment: Deployment in company.owned_servers():
		if deployment.site_id == site.id:
			rows.add_child(_server_line(deployment))
	return card


func _server_line(deployment: Deployment) -> HBoxContainer:
	var company: Company = _session.company
	var line: HBoxContainer = OsStyle.row()
	var serving: String = "à l'arrêt"
	if deployment.is_serving():
		serving = "%s · %d requête(s)" % [company.find_model(deployment.model_id).name, company.concurrent_on(deployment.id)]
	line.add_child(OsStyle.label("• %s · %d × %s · %s" % [deployment.name, deployment.gpu_count, deployment.gpu.name, serving],
			OsStyle.SIZE_SMALL, OsStyle.SUCCESS if deployment.is_serving() else OsStyle.TEXT_MUTED, true))
	if deployment.is_bought():
		var sell: Button = OsStyle.button("Revendre %s" % Money.format(ServerShop.resale_cents(_session.data.infra, deployment)))
		sell.name = "Sell_%s" % deployment.id
		sell.pressed.connect(func() -> void:
			var error: String = _session.sell_server(deployment.id)
			message.emit(error if not error.is_empty() else "%s revendu. Il part vivre une seconde vie chez un mineur de crypto." % deployment.name,
					not error.is_empty()))
		line.add_child(sell)
	return line


## Renvoi vers Monte-Tout, où l'on choisit les pièces.
func _workshop() -> PanelContainer:
	var workshop: Workshop = _session.company.workshop
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Workshop"
	var line: HBoxContainer = OsStyle.row(18)
	card.add_child(line)
	line.add_child(GpuArt.create(2, COLOR, false, 130))
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	rows.add_child(OsStyle.label("Choisissez les composants dans Monte-Tout, puis montez la machine vous-même sur l'établi du garage.",
			OsStyle.SIZE_BODY, OsStyle.TEXT, true))
	var waiting: String = "Rien n'attend sur l'établi."
	if not workshop.orders.is_empty():
		waiting = "En attente sur l'établi : %s (%d %%)." % [workshop.active().title, roundi(workshop.active().progress() * 100.0)]
	rows.add_child(OsStyle.label(waiting, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var open: Button = OsStyle.button("Ouvrir Monte-Tout", true, COLOR)
	open.name = "OpenMonteTout"
	open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open.pressed.connect(func() -> void: app_requested.emit(OsApps.MONTE_TOUT))
	line.add_child(open)
	return card


func _sale_card(site: SiteDef) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Sale_%s" % site.id
	var locked_site: bool = site.min_tier > _session.company.tier.index
	card.modulate = Color(1, 1, 1, 0.65) if locked_site else Color(1, 1, 1)
	var line: HBoxContainer = OsStyle.row(16)
	card.add_child(line)
	line.add_child(RackArt.create(site.slots, 0, 0, COLOR, 70))
	var rows: VBoxContainer = OsStyle.column(4)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	var title: Label = OsStyle.label(site.name, OsStyle.SIZE_TITLE, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var price: Label = OsStyle.label(Money.format(site.price_cents), OsStyle.SIZE_TITLE + 2, OsStyle.WARNING)
	price.add_theme_font_override("font", UiKit.FONT_BLACK)
	header.add_child(price)
	rows.add_child(header)
	rows.add_child(OsStyle.label("%d places · PUE %.2f · entretien %s / jour" % [site.slots, site.pue, Money.format(site.upkeep_cents_per_day)],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.label(site.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	var locked: bool = site.min_tier > _session.company.tier.index
	var buy: Button = OsStyle.button("Palier %s" % _session.data.tiers.at(site.min_tier).name if locked else "Acheter", not locked)
	buy.name = "Buy_%s" % site.id
	buy.disabled = locked
	buy.pressed.connect(func() -> void:
		var error: String = _session.buy_site(site.id)
		message.emit(error if not error.is_empty() else "%s est à vous. Les clés sont sous le paillasson." % site.name, not error.is_empty()))
	footer.add_child(buy)
	rows.add_child(footer)
	return card
