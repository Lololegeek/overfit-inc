class_name ProductsPage
extends OsAppPage
## Page Overfit Cloud : l'API facturée au token et le chatbot à abonnements.
## Pour chacun : machine, mise en ligne, prix, quota, bilan de la veille et courbe.

const COLOR: Color = Color(0.3, 0.86, 0.98)

var _api_machine: StringName = &""
var _chat_machine: StringName = &""


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var products: Products = company.products
	var settings: ProductSettings = _session.data.products
	var tiles: Array[Control] = [
		OsStyle.stat_tile("API hier", Money.format(products.api.last_revenue_cents if products.api.online else 0), COLOR),
		OsStyle.stat_tile("développeurs", "%d" % roundi(products.api.developers)),
		OsStyle.stat_tile("abonnés Pro", "%d" % roundi(products.chat.pro_users), OsStyle.SUCCESS),
		OsStyle.stat_tile("abonnements / mois", Money.format(roundi(products.chat.pro_users * products.chat.price_cents))),
	]
	add_child(OsStyle.app_hero(OsApps.OVERFIT_CLOUD,
			"Vendez en direct. Chaque requête de l'API ou du chatbot prend de la place sur sa machine : vos contrats la partagent.", tiles))
	_api_machine = _keep(products.api.online, products.api.deployment_id, _api_machine)
	_chat_machine = _keep(products.chat.online, products.chat.deployment_id, _chat_machine)
	_api_section(company, settings)
	_chat_section(company, settings)


func _keep(online: bool, current: StringName, wanted: StringName) -> StringName:
	if wanted.is_empty() and online:
		return current
	return MachinePicker.keep(_session.company, wanted)


func _api_section(company: Company, settings: ProductSettings) -> void:
	var api: ApiService = company.products.api
	var api_settings: ApiSettings = settings.api
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Api"
	var rows: VBoxContainer = OsStyle.column(10)
	card.add_child(rows)
	rows.add_child(_header(&"overfit_cloud", COLOR, api_settings.name, api_settings.tagline, api.online, api.deployment_id))
	if api_settings.min_tier > company.tier.index:
		rows.add_child(_locked(api_settings.min_tier))
	else:
		rows.add_child(ProductLauncher.build(self, _session, Products.API, api.online, api.deployment_id, _api_machine,
				func(id: StringName) -> void:
					_api_machine = id
					refresh.call_deferred()))
	rows.add_child(StepPicker.build("ApiPrice", "Prix / million de tokens", Money.format(api.price_cents),
			func(direction: int) -> void:
				_report(_session.set_api_price(ProductMarket.step(api_settings.price_steps_cents, api.price_cents, direction)))))
	rows.add_child(StepPicker.build("ApiQuota", "Quota (requêtes simultanées)", "illimité" if api.quota <= 0 else str(api.quota),
			func(direction: int) -> void:
				_report(_session.set_api_quota(ProductMarket.step(api_settings.quota_steps, api.quota, direction)))))
	var quality: float = company.products.quality_on(company, _api_machine if not api.online else api.deployment_id)
	var fair: float = ProductMarket.fair_price_cents(api_settings.reference_price_cents, quality, settings)
	rows.add_child(OsStyle.label("Prix juste pour ce modèle (qualité %.0f) : %s. Plus cher, moins de devs ; moins cher, plus de charge." % [
			quality, Money.format(roundi(fair))], OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	if api.online and not api.revenue_history.is_empty():
		rows.add_child(_last_day(api.last_ok, api.last_status, "%d requêtes servies · %d refusées · %d places sur la machine · %s" % [
				api.last_requests, api.last_rejected, api.load_slots, Money.format_signed(api.last_revenue_cents)]))
		rows.add_child(ShareChart.build(api.revenue_history, COLOR))
	add_child(card)


func _chat_section(company: Company, settings: ProductSettings) -> void:
	var chat: ChatService = company.products.chat
	var chat_settings: ChatSettings = settings.chat
	var card: PanelContainer = OsStyle.accent_card(OsStyle.SUCCESS)
	card.name = "Chat"
	var rows: VBoxContainer = OsStyle.column(10)
	card.add_child(rows)
	rows.add_child(_header(&"persona", OsStyle.SUCCESS, chat_settings.name, chat_settings.tagline, chat.online, chat.deployment_id))
	var users: float = chat.free_users + chat.pro_users
	if chat.online and users > 0.0:
		var gauges: HBoxContainer = OsStyle.row(18)
		gauges.add_child(OsRing.create(chat.pro_users / users, "%.0f %%" % (100.0 * chat.pro_users / users), "PASSÉS PRO", OsStyle.SUCCESS, 104))
		gauges.add_child(OsRing.create(clampf(users / 1000.0, 0.0, 1.0), "%d" % roundi(users), "UTILISATEURS", COLOR, 104))
		rows.add_child(gauges)
	if chat_settings.min_tier > company.tier.index:
		rows.add_child(_locked(chat_settings.min_tier))
	else:
		rows.add_child(ProductLauncher.build(self, _session, Products.CHAT, chat.online, chat.deployment_id, _chat_machine,
				func(id: StringName) -> void:
					_chat_machine = id
					refresh.call_deferred()))
	rows.add_child(StepPicker.build("ChatPrice", "Abonnement Pro / mois", Money.format(chat.price_cents),
			func(direction: int) -> void:
				_report(_session.set_chat_price(ProductMarket.step(chat_settings.price_steps_cents, chat.price_cents, direction)))))
	rows.add_child(StepPicker.build("ChatQuota", "Quota gratuit (messages/jour)", str(chat.free_quota),
			func(direction: int) -> void:
				_report(_session.set_chat_quota(ProductMarket.step(chat_settings.free_quota_steps, chat.free_quota, direction)))))
	rows.add_child(OsStyle.label("Un quota gratuit généreux attire du monde mais remplit les GPU ; un quota radin pousse vers le Pro.",
			OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	if chat.online and not chat.pro_history.is_empty():
		rows.add_child(_last_day(chat.last_ok, chat.last_status, "%d gratuits · %d Pro · +%d inscrits · %d passés Pro · %d départs · %d places" % [
				roundi(chat.free_users), roundi(chat.pro_users), chat.last_signups, chat.last_conversions,
				chat.last_departures, chat.load_slots]))
		rows.add_child(ShareChart.build(chat.pro_history, OsStyle.SUCCESS))
	add_child(card)


## Tête de carte d'un produit : médaillon, nom, accroche et état en ligne.
func _header(glyph: StringName, tint: Color, title: String, tagline: String, online: bool, deployment_id: StringName) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row(14)
	line.add_child(OsGlyphBadge.create(glyph, tint, 58, online))
	var texts: VBoxContainer = OsStyle.column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label: Label = OsStyle.label(title, OsStyle.SIZE_TITLE + 2, OsStyle.TEXT)
	name_label.add_theme_font_override("font", UiKit.FONT_BLACK)
	texts.add_child(name_label)
	texts.add_child(OsStyle.label(tagline, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	line.add_child(texts)
	var state: PanelContainer = UiKit.pill(("● " if online else "○ ") + _state(online, deployment_id), OsStyle.SUCCESS if online else OsStyle.TEXT_FAINT, OsStyle.SIZE_TINY + 1)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(state)
	return line


func _state(online: bool, deployment_id: StringName) -> String:
	if not online:
		return "hors ligne"
	var deployment: Deployment = _session.company.find_deployment(deployment_id)
	return "en ligne sur %s" % (deployment.name if deployment != null else "?")


func _locked(min_tier: int) -> Label:
	var note: Label = OsStyle.label("Disponible au palier « %s »." % _session.data.tiers.at(min_tier).name,
			OsStyle.SIZE_SMALL, OsStyle.WARNING, true)
	note.name = "Locked"
	return note


func _last_day(ok: bool, status: String, details: String) -> VBoxContainer:
	var box: VBoxContainer = OsStyle.column(2)
	box.name = "LastDay"
	box.add_child(OsStyle.label("Hier : %s" % status, OsStyle.SIZE_SMALL, OsStyle.SUCCESS if ok else OsStyle.DANGER, true))
	box.add_child(OsStyle.label(details, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return box


func _report(error: String) -> void:
	if not error.is_empty():
		message.emit(error, true)
