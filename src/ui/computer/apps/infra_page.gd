class_name InfraPage
extends OsAppPage
## Page Matos : les lieux possédés et leurs serveurs, l'atelier pour monter un
## serveur à soi, puis les lieux à acheter, du garage au datacenter au bord du lac.

const COLOR: Color = Color(0.98, 0.56, 0.3)
const GPU_COUNTS: Array[int] = [1, 2, 4, 8]

var _site_id: StringName = &""
var _gpu_id: StringName = &""
var _count: int = 1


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
	add_child(OsStyle.section("Atelier : monter un serveur"))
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


func _workshop() -> PanelContainer:
	var company: Company = _session.company
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Workshop"
	var rows: VBoxContainer = OsStyle.column(8)
	card.add_child(rows)
	var sites: Array[SiteDef] = []
	for site_id: StringName in company.infra.sites:
		sites.append(_session.data.infra.find_site(site_id))
	if not _has_site(sites, _site_id):
		_site_id = _first_free_site(sites)
	var gpus: Array[GpuSpec] = _session.data.gpus.all()
	if _session.data.gpus.find(_gpu_id) == null and not gpus.is_empty():
		_gpu_id = gpus[0].id
	var pickers: HBoxContainer = OsStyle.row()
	pickers.add_child(_site_picker(sites))
	pickers.add_child(_gpu_picker(gpus))
	pickers.add_child(_count_picker())
	rows.add_child(pickers)
	var gpu: GpuSpec = _session.data.gpus.find(_gpu_id)
	if gpu == null:
		return card
	var preview: HBoxContainer = OsStyle.row(18)
	preview.add_child(GpuArt.create(_count, COLOR, false, 170))
	var preview_rows: VBoxContainer = OsStyle.column(6)
	preview_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.add_child(preview_rows)
	rows.add_child(preview)
	var price: int = company.server_price_cents(gpu, _count, _session.time.clock.day())
	var site: SiteDef = _session.data.infra.find_site(_site_id)
	var watts: float = Deployment.BASE_POWER_WATTS + gpu.power_watts * _count
	var power: int = roundi(watts * 24.0 / 1000.0 * _session.data.economy.electricity_eur_per_kwh * 100.0 * (site.pue if site != null else 1.0))
	var gpu_title: Label = OsStyle.label("%d × %s" % [_count, gpu.name], OsStyle.SIZE_TITLE, OsStyle.TEXT, true)
	gpu_title.add_theme_font_override("font", UiKit.FONT_BOLD)
	preview_rows.add_child(gpu_title)
	var specs: HFlowContainer = HFlowContainer.new()
	specs.add_theme_constant_override("h_separation", 6)
	specs.add_theme_constant_override("v_separation", 6)
	for text: String in ["%.0f Go de VRAM" % (gpu.vram_gb * _count), "%.0f Go/s" % gpu.bandwidth_gbps, "%s d'électricité / jour" % Money.format(power)]:
		specs.add_child(UiKit.pill(text, COLOR, OsStyle.SIZE_TINY))
	preview_rows.add_child(specs)
	preview_rows.add_child(OsStyle.label("%d × %s : %.0f Go de VRAM, %.0f Go/s · %s d'électricité par jour" % [_count, gpu.name,
			gpu.vram_gb * _count, gpu.bandwidth_gbps, Money.format(power)], OsStyle.SIZE_TINY, OsStyle.TEXT_FAINT, true))
	if not gpu.flavor_text.is_empty():
		preview_rows.add_child(OsStyle.label(gpu.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var footer: HBoxContainer = OsStyle.row(10)
	var amount: Label = OsStyle.label(Money.format(price), OsStyle.SIZE_TITLE + 4, OsStyle.WARNING)
	amount.add_theme_font_override("font", UiKit.FONT_BLACK)
	footer.add_child(amount)
	footer.add_child(OsStyle.label("revente %d %%" % roundi(_session.data.infra.resale_ratio * 100.0), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	footer.add_child(OsStyle.spacer())
	var locked_tier: int = _session.data.infra.gpu_min_tier(gpu)
	var locked: bool = locked_tier > company.tier.index
	var build: Button = OsStyle.button("Palier %s" % _session.data.tiers.at(locked_tier).name if locked else "Acheter et monter", not locked)
	build.name = "Build"
	build.disabled = locked or site == null
	build.pressed.connect(func() -> void:
		var error: String = _session.build_server(_site_id, _gpu_id, _count)
		message.emit(error if not error.is_empty() else Provider.pick_line(_session.data.infra.build_lines, company.infra.rng),
				not error.is_empty()))
	footer.add_child(build)
	rows.add_child(footer)
	return card


func _site_picker(sites: Array[SiteDef]) -> OptionButton:
	var picker: OptionButton = OsStyle.option_button()
	picker.name = "SitePicker"
	for i: int in sites.size():
		picker.add_item("%s (%d / %d)" % [sites[i].name, _session.company.site_used(sites[i].id), sites[i].slots])
		picker.set_item_metadata(i, sites[i].id)
		if sites[i].id == _site_id:
			picker.select(i)
	picker.item_selected.connect(func(index: int) -> void:
		_site_id = picker.get_item_metadata(index) as StringName
		refresh.call_deferred())
	return picker


func _gpu_picker(gpus: Array[GpuSpec]) -> OptionButton:
	var picker: OptionButton = OsStyle.option_button()
	picker.name = "GpuPicker"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: int in gpus.size():
		var gpu: GpuSpec = gpus[i]
		var tier_needed: int = _session.data.infra.gpu_min_tier(gpu)
		var lock: String = " · palier %d" % tier_needed if tier_needed > _session.company.tier.index else ""
		picker.add_item("%s · %.0f Go · %s%s" % [gpu.name, gpu.vram_gb, Money.format(gpu.price_eur * 100), lock])
		picker.set_item_metadata(i, gpu.id)
		if gpu.id == _gpu_id:
			picker.select(i)
	picker.item_selected.connect(func(index: int) -> void:
		_gpu_id = picker.get_item_metadata(index) as StringName
		refresh.call_deferred())
	return picker


func _count_picker() -> OptionButton:
	var picker: OptionButton = OsStyle.option_button()
	picker.name = "CountPicker"
	var index: int = 0
	for count: int in GPU_COUNTS:
		if count > _session.data.infra.max_gpus_per_server:
			continue
		picker.add_item("× %d" % count)
		picker.set_item_metadata(index, count)
		if count == _count:
			picker.select(index)
		index += 1
	picker.item_selected.connect(func(selected: int) -> void:
		_count = picker.get_item_metadata(selected) as int
		refresh.call_deferred())
	return picker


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
		if error.is_empty():
			_site_id = site.id
		message.emit(error if not error.is_empty() else "%s est à vous. Les clés sont sous le paillasson." % site.name, not error.is_empty()))
	footer.add_child(buy)
	rows.add_child(footer)
	return card


func _has_site(sites: Array[SiteDef], site_id: StringName) -> bool:
	for site: SiteDef in sites:
		if site.id == site_id:
			return true
	return false


## Le premier lieu qui a encore de la place, sinon le premier tout court.
func _first_free_site(sites: Array[SiteDef]) -> StringName:
	for site: SiteDef in sites:
		if _session.company.site_used(site.id) < site.slots:
			return site.id
	return sites[0].id if not sites.is_empty() else &""
