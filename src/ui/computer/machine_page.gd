class_name MachinePage
extends VBoxContainer
## Page Machine : le PC du garage, son GPU, et le modèle à y charger.
## Le choix modèle + quantification affiche un aperçu (VRAM, débit, scores)
## avant de déployer.

signal message(text: String, is_error: bool)

var _session: GameSession
var _deployment: Deployment
var _model_picker: OptionButton
var _quant_picker: OptionButton
var _preview: VBoxContainer
var _model_ids: Array[StringName] = []
var _quant_ids: Array[StringName] = []


func bind(session: GameSession) -> void:
	_session = session
	add_theme_constant_override("separation", 10)


func refresh() -> void:
	OsStyle.clear(self)
	_deployment = _session.company.find_deployment(Company.HOME_DEPLOYMENT)
	add_child(_hardware_card())
	add_child(_deploy_card())
	_update_preview()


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
	var serving: String = "Aucun modèle chargé : tous les contrats échouent."
	var color: Color = OsStyle.WARNING
	if _deployment.is_serving():
		serving = "En service : %s en %s · %d requête(s) simultanée(s)" % [
			_session.data.models.find(_deployment.model_id).name,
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
	_preview = OsStyle.column(4)
	rows.add_child(_preview)
	return card


func _fill_pickers() -> void:
	_model_ids.clear()
	_quant_ids.clear()
	for model: ModelSpec in _session.data.models.all():
		_model_ids.append(model.id)
		_model_picker.add_item("%s · %s · %s B" % [model.name, model.publisher, _format_params(model.advertised_params_b)])
	for quant: Quantization in _session.data.quantizations.all():
		_quant_ids.append(quant.id)
		_quant_picker.add_item(quant.label)
	_model_picker.select(maxi(0, _model_ids.find(_deployment.model_id)))
	var default_quant: StringName = _deployment.quant_id if _deployment.is_serving() else &"q4"
	_quant_picker.select(maxi(0, _quant_ids.find(default_quant)))


func _selected_model() -> ModelSpec:
	return _session.data.models.find(_model_ids[_model_picker.selected])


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


static func _format_params(billions: float) -> String:
	return ("%.0f" % billions) if billions >= 10.0 or is_equal_approx(billions, roundf(billions)) else ("%.1f" % billions)
