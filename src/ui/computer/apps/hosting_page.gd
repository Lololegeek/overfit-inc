class_name HostingPage
extends OsAppPage
## Page CloudShop : les serveurs loués, puis la vitrine de chaque hébergeur.
## La vitrine montre ce que l'hébergeur annonce ; la vérité arrive après la
## signature.


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var rentals: Array[Deployment] = company.rentals()
	var rent: int = 0
	for deployment: Deployment in rentals:
		rent += deployment.rental.price_per_day_cents
	var tiles: Array[Control] = [
		OsStyle.stat_tile("serveurs loués", str(rentals.size()), OsStyle.ACCENT),
		OsStyle.stat_tile("loyers / jour", Money.format(rent), OsStyle.WARNING),
	]
	add_child(OsStyle.app_hero(OsApps.CLOUD_SHOP, "Les vitrines promettent. Les serveurs tombent. Lisez les petites lignes.", tiles))
	add_child(OsStyle.section("Mes serveurs loués · %d" % rentals.size()))
	if rentals.is_empty():
		add_child(OsStyle.label("Aucun serveur loué. Tout repose sur la RX 6600 et sa bonne volonté.",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	for deployment: Deployment in rentals:
		add_child(_rental_card(deployment))
	add_child(OsStyle.section("Vitrines des hébergeurs"))
	for provider: Provider in _session.data.providers.all():
		add_child(_provider_card(provider))


func _rental_card(deployment: Deployment) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(OsStyle.DANGER if deployment.rental.outages > 0 else OsStyle.ACCENT)
	var line: HBoxContainer = OsStyle.row(16)
	card.add_child(line)
	line.add_child(GpuArt.create(deployment.gpu_count, OsApps.find(OsApps.CLOUD_SHOP).icon_color, deployment.is_serving(), 150))
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var rental: Rental = deployment.rental
	var provider: Provider = _session.data.providers.find(rental.provider_id)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(deployment.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label("%d × %s · %.0f Go" % [deployment.gpu_count, deployment.gpu.name,
			deployment.gpu.vram_gb * deployment.gpu_count], OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("%s / jour" % Money.format(rental.price_per_day_cents), OsStyle.SIZE_BODY, OsStyle.WARNING))
	rows.add_child(header)
	rows.add_child(OsStyle.label(rental.location_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var serving: String = "Aucun modèle chargé : ouvrez GPU Manager pour en déployer un."
	if deployment.is_serving():
		serving = "En service : %s en %s · %d requête(s) simultanée(s)" % [
			_session.company.find_model(deployment.model_id).name,
			_session.data.quantizations.find(deployment.quant_id).label,
			_session.company.concurrent_on(deployment.id)]
	rows.add_child(OsStyle.label(serving, OsStyle.SIZE_SMALL, OsStyle.SUCCESS if deployment.is_serving() else OsStyle.WARNING, true))
	if rental.outages > 0:
		rows.add_child(OsStyle.label("%d panne%s depuis la signature. Dernière : %s" % [rental.outages,
				"s" if rental.outages > 1 else "", rental.last_outage_text], OsStyle.SIZE_SMALL, OsStyle.DANGER, true))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.label("Chez %s" % (provider.name if provider != null else "?"), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	footer.add_child(OsStyle.spacer())
	var release: Button = OsStyle.button("Rendre le serveur")
	release.pressed.connect(func() -> void:
		var error: String = _session.release_server(deployment.id)
		message.emit(error if not error.is_empty() else "%s rendu. Bon débarras (ou pas)." % deployment.name, not error.is_empty()))
	footer.add_child(release)
	rows.add_child(footer)
	return card


func _provider_card(provider: Provider) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Provider_%s" % provider.id
	card.add_theme_stylebox_override("panel", OsStyle.panel(Color(0.08, 0.07, 0.15, 0.9), Color(1, 1, 1, 0.1), 18))
	var rows: VBoxContainer = OsStyle.column(10)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row(14)
	header.add_child(OsAvatar.create(provider.name, 54))
	var texts: VBoxContainer = OsStyle.column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = OsStyle.label(provider.name, OsStyle.SIZE_TITLE + 2, OsStyle.TEXT)
	title.add_theme_font_override("font", UiKit.FONT_BLACK)
	texts.add_child(title)
	texts.add_child(OsStyle.label(provider.sla_text, OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	header.add_child(texts)
	var tagline: PanelContainer = UiKit.pill(provider.tagline, OsAvatar.tint_of(provider.name), OsStyle.SIZE_TINY + 1)
	tagline.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(tagline)
	rows.add_child(header)
	rows.add_child(OsStyle.label(provider.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	var shelf: HFlowContainer = HFlowContainer.new()
	shelf.add_theme_constant_override("h_separation", 10)
	shelf.add_theme_constant_override("v_separation", 10)
	for offer: ServerOffer in provider.offers:
		shelf.add_child(_offer_row(offer))
	rows.add_child(shelf)
	return card


## Fiche d'une offre en vitrine : la carte annoncée, le prix en gros, le bouton.
func _offer_row(offer: ServerOffer) -> PanelContainer:
	var locked: bool = offer.min_tier > _session.company.tier.index
	var box: PanelContainer = PanelContainer.new()
	box.custom_minimum_size = Vector2(250, 0)
	var style: StyleBoxFlat = OsStyle.panel(Color(1, 1, 1, 0.035), Color(1, 1, 1, 0.1), 14)
	style.border_width_top = 3
	style.border_color = Color(OsApps.find(OsApps.CLOUD_SHOP).icon_color, 0.3 if locked else 0.8)
	box.add_theme_stylebox_override("panel", style)
	box.modulate = Color(1, 1, 1, 0.6) if locked else Color(1, 1, 1)
	var rows: VBoxContainer = OsStyle.column(6)
	box.add_child(rows)
	var art: CenterContainer = CenterContainer.new()
	art.add_child(GpuArt.create(offer.advertised_gpu_count, OsApps.find(OsApps.CLOUD_SHOP).icon_color, false, 150))
	rows.add_child(art)
	var name_label: Label = OsStyle.label(offer.name, OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	name_label.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(name_label)
	var setup: String = "installation offerte" if offer.setup_fee_cents == 0 else "installation %s" % Money.format(offer.setup_fee_cents)
	rows.add_child(OsStyle.label("%s · %s" % [offer.advertised_label(), setup], OsStyle.SIZE_TINY + 1, OsStyle.TEXT_MUTED, true))
	var price_line: HBoxContainer = OsStyle.row(4)
	var price: int = _session.company.rent_price_cents(offer, _session.time.clock.day())
	var amount: Label = OsStyle.label(Money.format(price), OsStyle.SIZE_TITLE + 2,
			OsStyle.WARNING if price > offer.price_per_day_cents else OsStyle.SUCCESS)
	amount.add_theme_font_override("font", UiKit.FONT_BLACK)
	price_line.add_child(amount)
	price_line.add_child(OsStyle.label("/ jour", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	rows.add_child(price_line)
	rows.add_child(OsStyle.label(offer.flavor_text, OsStyle.SIZE_TINY + 1, OsStyle.TEXT_FAINT, true))
	var rent: Button = OsStyle.button("Palier %s" % _session.data.tiers.at(offer.min_tier).name if locked else "Louer", not locked)
	rent.name = "Rent_%s" % offer.id
	rent.disabled = locked
	rent.pressed.connect(func() -> void: _rent(offer))
	rows.add_child(rent)
	return box


func _rent(offer: ServerOffer) -> void:
	var error: String = _session.rent_server(offer.id)
	if not error.is_empty():
		message.emit(error, true)
		return
	var rentals: Array[Deployment] = _session.company.rentals()
	var deployment: Deployment = rentals[rentals.size() - 1]
	var text: String = "%s est prêt. %s" % [deployment.name, deployment.rental.location_text]
	if offer.is_misleading():
		text = "Surprise : vos « %s » sont en réalité %s. Le commercial ne répond plus." % [
			offer.advertised_label(), offer.delivered_label()]
	message.emit(text, false)
