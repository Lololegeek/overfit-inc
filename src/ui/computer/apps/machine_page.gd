class_name MachinePage
extends OsAppPage
## Page Machine : une machine (PC du garage ou serveur loué), ses GPU, et le
## modèle à y charger.
## Le choix modèle + quantification affiche un aperçu (VRAM, débit, scores)
## avant de déployer.

var _deployment: Deployment
var _deployment_id: StringName = Company.HOME_DEPLOYMENT
var _model_picker: OptionButton
var _quant_picker: OptionButton
var _preview: VBoxContainer
var _model_ids: Array[StringName] = []
var _quant_ids: Array[StringName] = []
var _chosen_model: StringName = &""
var _chosen_quant: StringName = &""


func refresh() -> void:
	_remember_selection()
	OsStyle.clear(self)
	_deployment_id = MachinePicker.keep(_session.company, _deployment_id)
	_deployment = _session.company.find_deployment(_deployment_id)
	var serving: int = _session.company.deployments().filter(func(d: Deployment) -> bool: return d.is_serving()).size()
	var tiles: Array[Control] = [
		OsStyle.stat_tile("machines", str(_session.company.deployments().size()), OsStyle.ACCENT),
		OsStyle.stat_tile("en service", str(serving), OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.GPU_MANAGER, "Choisir un modèle, le compresser, prier pour la VRAM.", tiles))
	add_child(_machine_row())
	add_child(_hardware_card())
	add_child(_deploy_card())
	_update_preview()


func _machine_row() -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(OsStyle.label("Machine", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	var picker: OptionButton = MachinePicker.build(_session.company, _deployment_id)
	picker.name = "MachinePicker"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(func(_index: int) -> void:
		_deployment_id = MachinePicker.selected_id(picker)
		# Nouvelle machine : on repart de son modèle chargé, pas du choix précédent.
		_model_picker = null
		_quant_picker = null
		_chosen_model = &""
		_chosen_quant = &""
		refresh.call_deferred())
	line.add_child(picker)
	return line


func _hardware_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	var gpu: GpuSpec = _deployment.gpu
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(_deployment.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("%d × %s · %.0f Go · %.0f W" % [_deployment.gpu_count, gpu.name,
			gpu.vram_gb * _deployment.gpu_count, _deployment.power_watts()], OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	rows.add_child(header)
	rows.add_child(OsStyle.label(gpu.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	if _deployment.is_rented():
		rows.add_child(OsStyle.label(_deployment.rental.location_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var serving: String = "Aucun modèle chargé : tous les contrats échouent."
	var color: Color = OsStyle.WARNING
	if _deployment.is_serving():
		serving = "En service : %s en %s · %d requête(s) simultanée(s)" % [
			_session.company.find_model(_deployment.model_id).name,
			_session.data.quantizations.find(_deployment.quant_id).label,
			_session.company.concurrent_on(_deployment.id)]
		color = OsStyle.SUCCESS
	rows.add_child(OsStyle.label(serving, OsStyle.SIZE_SMALL, color, true))
	return card


func _deploy_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	var rows: VBoxContainer = OsStyle.column(8)
	card.add_child(rows)
	rows.add_child(OsStyle.label("Charger un modèle", OsStyle.SIZE_BODY))
	var pickers: HBoxContainer = OsStyle.row()
	_model_picker = OsStyle.option_button()
	_model_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quant_picker = OsStyle.option_button()
	_fill_pickers()
	_model_picker.item_selected.connect(func(_index: int) -> void: _update_preview())
	_quant_picker.item_selected.connect(func(_index: int) -> void: _update_preview())
	pickers.add_child(_model_picker)
	pickers.add_child(_quant_picker)
	var deploy: Button = OsStyle.button("Déployer", true)
	deploy.pressed.connect(_on_deploy_pressed)
	pickers.add_child(deploy)
	rows.add_child(pickers)
	var site_servers: int = _site_server_count()
	if site_servers > 1:
		var site: SiteDef = _session.data.infra.find_site(_deployment.site_id)
		var everywhere: Button = OsStyle.button("Déployer sur les %d serveurs de %s" % [site_servers, site.name])
		everywhere.name = "DeploySiteButton"
		everywhere.pressed.connect(_on_deploy_site_pressed)
		rows.add_child(everywhere)
	_preview = OsStyle.column(4)
	rows.add_child(_preview)
	return card


## La page se reconstruit quand la partie change (contrat signé dans une autre
## fenêtre, nouveau jour) : on garde le choix en cours de l'utilisateur.
func _remember_selection() -> void:
	if not is_instance_valid(_model_picker) or not is_instance_valid(_quant_picker):
		return
	if _model_picker.selected >= 0 and _model_picker.selected < _model_ids.size():
		_chosen_model = _model_ids[_model_picker.selected]
	if _quant_picker.selected >= 0 and _quant_picker.selected < _quant_ids.size():
		_chosen_quant = _quant_ids[_quant_picker.selected]


func _fill_pickers() -> void:
	_model_ids.clear()
	_quant_ids.clear()
	for model: ModelSpec in _session.company.all_models():
		_model_ids.append(model.id)
		_model_picker.add_item("%s · %s · %s B" % [model.name, model.publisher, _format_params(model.advertised_params_b)])
	for quant: Quantization in _session.data.quantizations.all():
		_quant_ids.append(quant.id)
		_quant_picker.add_item(quant.label)
	var model_id: StringName = _chosen_model if _chosen_model != &"" else _deployment.model_id
	_model_picker.select(maxi(0, _model_ids.find(model_id)))
	var default_quant: StringName = _deployment.quant_id if _deployment.is_serving() else &"q4"
	var quant_id: StringName = _chosen_quant if _chosen_quant != &"" else default_quant
	_quant_picker.select(maxi(0, _quant_ids.find(quant_id)))


func _selected_model() -> ModelSpec:
	return _session.company.find_model(_model_ids[_model_picker.selected])


func _selected_quant() -> Quantization:
	return _session.data.quantizations.find(_quant_ids[_quant_picker.selected])


func _update_preview() -> void:
	OsStyle.clear(_preview)
	var data: GameData = _session.data
	var model: ModelSpec = _selected_model()
	var quant: Quantization = _selected_quant()
	var load: int = maxi(1, _session.company.concurrent_on(_deployment.id))
	var estimate: InferenceEstimate = InferencePerf.estimate(model, quant, _deployment.gpu,
			_deployment.gpu_count, Workload.new(load), data.perf)
	if estimate.fits:
		_preview.add_child(OsStyle.label("VRAM %.1f / %.0f Go · %.0f tok/s par requête pour %d requête(s) · premier token en %.2f s" % [
			estimate.vram_required_gb, estimate.vram_available_gb, estimate.stream_tokens_per_s, load,
			estimate.time_to_first_token_s], OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
	else:
		_preview.add_child(OsStyle.label("Ne tient pas : %.1f Go requis pour %.0f Go de VRAM." % [
			estimate.vram_required_gb, estimate.vram_available_gb], OsStyle.SIZE_SMALL, OsStyle.DANGER, true))
	var scores: PackedStringArray = []
	for bench: BenchDef in data.benches.all():
		scores.append("%s %.1f" % [bench.name, BenchScore.expected(model, quant, bench, data.scaling)])
	_preview.add_child(OsStyle.label("Scores attendus : " + " · ".join(scores), OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	if model.is_mislabeled():
		_preview.add_child(OsStyle.label("Étiquette : %s B annoncés, %s B mesurés." % [
			_format_params(model.advertised_params_b), _format_params(model.params_b)], OsStyle.SIZE_SMALL, OsStyle.WARNING))
	_preview.add_child(OsStyle.label(model.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))


func _on_deploy_pressed() -> void:
	var model: ModelSpec = _selected_model()
	var quant: Quantization = _selected_quant()
	var error: String = _session.deploy(_deployment.id, model.id, quant.id)
	message.emit(error if not error.is_empty() else "%s en %s chargé sur %s." % [model.name, quant.label, _deployment.name],
			not error.is_empty())


## Serveurs possédés dans le même lieu que la machine affichée (0 pour une location).
func _site_server_count() -> int:
	if _deployment.is_rented() or _session.data.infra.find_site(_deployment.site_id) == null:
		return 0
	return SiteDeploy.servers_at(_session.company, _deployment.site_id).size()


func _on_deploy_site_pressed() -> void:
	var model: ModelSpec = _selected_model()
	var quant: Quantization = _selected_quant()
	var result: SiteDeploy = _session.deploy_site(_deployment.site_id, model.id, quant.id)
	message.emit(result.summary(model.name, quant.label), not result.error.is_empty())


static func _format_params(billions: float) -> String:
	return ("%.0f" % billions) if billions >= 10.0 or is_equal_approx(billions, roundf(billions)) else ("%.1f" % billions)
