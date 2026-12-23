class_name ContractCard
extends PanelContainer
## Carte d'un contrat : client, demande, exigences, paiement, prévision de SLA
## sur la machine du joueur et action (accepter ou résilier).

signal accept_pressed(contract_id: int)
signal cancel_pressed(contract_id: int)

const CONFIRM_SECONDS: float = 3.0

var _contract: Contract
var _cancel_button: Button
var _cancel_armed: bool = false


static func build(contract: Contract, prediction: SlaResult, data: GameData, today: int,
		breaks: Array[Contract] = []) -> ContractCard:
	var card: ContractCard = ContractCard.new()
	card._contract = contract
	var tint: Color = OsStyle.SUCCESS if prediction.ok and breaks.is_empty() else (OsStyle.WARNING if prediction.ok else OsStyle.DANGER)
	var box: StyleBoxFlat = OsStyle.panel(Color(0.07, 0.065, 0.13, 0.92), Color(tint, 0.35), 16)
	box.set_corner_radius_all(14)
	box.border_width_left = 4
	card.add_theme_stylebox_override("panel", box)
	var line: HBoxContainer = OsStyle.row(14)
	card.add_child(line)
	var avatar: OsAvatar = OsAvatar.create(contract.client_name, 52)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(avatar)
	var rows: VBoxContainer = OsStyle.column(8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	rows.add_child(card._header())
	rows.add_child(OsStyle.label("« %s »" % contract.request_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(_requirement_chips(contract, data))
	if contract.is_active():
		rows.add_child(OsMeter.create("Jour %d sur %d" % [contract.days_served, contract.duration_days],
				_terms(contract), float(contract.days_served) / float(maxi(contract.duration_days, 1)), OsStyle.ACCENT))
	else:
		rows.add_child(OsStyle.label(_terms(contract), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	if not breaks.is_empty():
		var warning: Label = OsStyle.label(_breaks_text(breaks), OsStyle.SIZE_SMALL, OsStyle.WARNING, true)
		warning.name = "BreaksWarning"
		rows.add_child(warning)
	rows.add_child(card._footer(prediction, today))
	return card


## Exigences du client en pastilles : une par critère.
static func _requirement_chips(contract: Contract, data: GameData) -> HFlowContainer:
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var bench: BenchDef = data.benches.find(contract.bench_id)
	var requests: int = contract.workload.concurrent_requests
	for text: String in ["%d requête%s" % [requests, "s" if requests > 1 else ""], "≥ %.0f tok/s" % contract.min_stream_tps,
			"réponse ≤ %.0f s" % contract.max_response_s, "%s ≥ %.0f" % [bench.name, contract.min_score]]:
		flow.add_child(UiKit.pill(text, OsStyle.ACCENT, OsStyle.SIZE_TINY))
	return flow


static func _breaks_text(breaks: Array[Contract]) -> String:
	var names: Array[String] = []
	for broken: Contract in breaks:
		names.append(broken.client_name)
	return "⚠ Sur cette machine, signer ferait lâcher %d contrat(s) en cours : %s." % [breaks.size(), ", ".join(names)]


func _header() -> HBoxContainer:
	var header: HBoxContainer = OsStyle.row(10)
	var client: Label = OsStyle.label(_contract.client_name, OsStyle.SIZE_TITLE, OsStyle.TEXT)
	client.add_theme_font_override("font", UiKit.FONT_BOLD)
	header.add_child(client)
	var kind: PanelContainer = UiKit.pill(_contract.client_type_name, OsAvatar.tint_of(_contract.client_name), OsStyle.SIZE_TINY)
	kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(kind)
	header.add_child(OsStyle.spacer())
	var pay: Label = OsStyle.label(Money.format(_contract.daily_pay_cents), OsStyle.SIZE_TITLE + 3, OsStyle.SUCCESS)
	pay.add_theme_font_override("font", UiKit.FONT_BLACK)
	header.add_child(pay)
	header.add_child(OsStyle.label("/ jour", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	return header


static func _requirements(contract: Contract, data: GameData) -> String:
	var bench: BenchDef = data.benches.find(contract.bench_id)
	var requests: int = contract.workload.concurrent_requests
	return "%d requête%s simultanée%s · ≥ %.0f tok/s · réponse ≤ %.0f s · %s ≥ %.0f" % [
		requests, "s" if requests > 1 else "", "s" if requests > 1 else "",
		contract.min_stream_tps, contract.max_response_s, bench.name, contract.min_score]


static func _terms(contract: Contract) -> String:
	if contract.is_active():
		var failed: String = "" if contract.days_failed == 0 else " · %d jour%s raté%s" % [
			contract.days_failed, "s" if contract.days_failed > 1 else "", "s" if contract.days_failed > 1 else ""]
		return "Jour %d sur %d%s · pénalité %s par jour raté" % [
			contract.days_served, contract.duration_days, failed, Money.format(contract.penalty_cents)]
	return "%d jours · jusqu'à %s au total · pénalité %s par jour raté" % [
		contract.duration_days, Money.format(contract.total_value_cents()), Money.format(contract.penalty_cents)]


func _footer(prediction: SlaResult, today: int) -> HBoxContainer:
	var footer: HBoxContainer = OsStyle.row(10)
	var verdict: Label = OsStyle.label(_verdict_text(prediction), OsStyle.SIZE_SMALL,
			OsStyle.SUCCESS if prediction.ok else OsStyle.DANGER, true)
	verdict.add_theme_font_override("font", UiKit.FONT_BOLD)
	verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(verdict)
	if _contract.is_offer():
		var days_left: int = _contract.offer_expires_day - today
		footer.add_child(OsStyle.label("Expire ce soir" if days_left <= 0 else "Expire dans %d j" % days_left,
				OsStyle.SIZE_SMALL, OsStyle.WARNING if days_left <= 0 else OsStyle.TEXT_FAINT))
		var accept: Button = OsStyle.button("Accepter", true)
		accept.pressed.connect(func() -> void: accept_pressed.emit(_contract.id))
		footer.add_child(accept)
	elif _contract.is_active():
		_cancel_button = OsStyle.button("Résilier")
		_cancel_button.pressed.connect(_on_cancel_pressed)
		footer.add_child(_cancel_button)
	return footer


func _verdict_text(prediction: SlaResult) -> String:
	var prefix: String = "Prévision : " if _contract.is_offer() else "Aujourd'hui : "
	if prediction.ok:
		return "%s✓ SLA tenu (%.0f tok/s, %.1f s)" % [prefix,
				prediction.estimate.stream_tokens_per_s, prediction.estimate.response_time_s]
	return "%s✗ %s" % [prefix, prediction.summary()]


## Résilier coûte cher : premier clic pour armer, second pour confirmer.
func _on_cancel_pressed() -> void:
	if _cancel_armed:
		cancel_pressed.emit(_contract.id)
		return
	_cancel_armed = true
	_cancel_button.text = "Confirmer (pénalité)"
	_cancel_button.add_theme_color_override("font_color", OsStyle.DANGER)
	get_tree().create_timer(CONFIRM_SECONDS).timeout.connect(_disarm_cancel)


func _disarm_cancel() -> void:
	if not is_instance_valid(_cancel_button):
		return
	_cancel_armed = false
	_cancel_button.text = "Résilier"
	_cancel_button.add_theme_color_override("font_color", OsStyle.TEXT)
