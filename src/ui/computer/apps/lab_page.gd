class_name LabPage
extends OsAppPage
## Page Labo : l'entraînement en cours, un nouveau projet avec son devis et ses
## scores prévus, puis les modèles maison déjà sortis.

var _form: LabPlanForm = LabPlanForm.new()
var _preview: VBoxContainer
var _start: Button


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_form) and _form.get_parent() == null:
		_form.free()


func refresh() -> void:
	# Le formulaire garde les choix du joueur : on le détache avant de vider la page.
	if _form.get_parent() != null:
		_form.get_parent().remove_child(_form)
	OsStyle.clear(self)
	var lab: Lab = _session.company.lab
	var tiles: Array[Control] = [
		OsStyle.stat_tile("modèles maison", str(lab.models.size()), OsStyle.SUCCESS),
		OsStyle.stat_tile("vitesse", "×%.2f" % _session.company.lab_speed_multiplier(), OsStyle.ACCENT),
	]
	add_child(OsStyle.app_hero(OsApps.LAB, "Ici on brûle des GPU pour gagner trois points sur un bench. C'est la science.", tiles))
	if lab.is_busy():
		add_child(_run_card(lab.run))
	else:
		add_child(_plan_card())
	if not lab.models.is_empty():
		add_child(_models_card(lab))


func _run_card(run: TrainingRun) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Run"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var cluster: TrainingCluster = _session.company.training_cluster(run.plan.cluster_id)
	rows.add_child(OsStyle.label("En cours : %s" % run.model_name, OsStyle.SIZE_TITLE, OsStyle.ACCENT, true))
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Progress"
	bar.max_value = 100.0
	bar.value = run.fraction() * 100.0
	rows.add_child(bar)
	if cluster == null:
		rows.add_child(OsStyle.label("En pause : aucun de vos serveurs n'est libre (un contrat ou un produit tourne sur chacun).",
				OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	else:
		rows.add_child(OsStyle.label("%s · encore ~%d jour(s) sans incident · %s par jour" % [cluster.name,
				run.days_left(cluster), Money.format(cluster.cents_per_day())], OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	var stop: Button = OsStyle.button("Arrêter l'entraînement")
	stop.name = "CancelButton"
	stop.pressed.connect(func() -> void:
		var error: String = _session.cancel_training()
		message.emit(error if not error.is_empty() else "Entraînement arrêté. Les GPU loués vous remercient.", not error.is_empty()))
	rows.add_child(stop)
	return card


func _plan_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Plan"
	var rows: VBoxContainer = OsStyle.column(8)
	card.add_child(rows)
	rows.add_child(OsStyle.label("Nouveau projet", OsStyle.SIZE_BODY))
	_form.build(_session.company)
	if not _form.plan_changed.is_connected(_on_plan_changed):
		_form.plan_changed.connect(_on_plan_changed)
	rows.add_child(_form)
	_preview = OsStyle.column(4)
	_preview.name = "Preview"
	rows.add_child(_preview)
	_start = OsStyle.button("Lancer l'entraînement", true)
	_start.name = "StartButton"
	_start.pressed.connect(_on_start_pressed)
	rows.add_child(_start)
	_update_preview()
	return card


func _on_plan_changed() -> void:
	refresh.call_deferred()


func _update_preview() -> void:
	OsStyle.clear(_preview)
	var company: Company = _session.company
	var settings: TrainingSettings = _session.data.training
	var plan: TrainingPlan = _form.plan()
	var base: ModelSpec = company.find_model(plan.base_model_id) if plan.is_fine_tune() else null
	var cluster: TrainingCluster = company.training_cluster(plan.cluster_id)
	var days: int = plan.days_on(cluster, base)
	_preview.add_child(OsStyle.label("Mémoire : %s Go sur %s Go de la grappe" % [_compact(plan.memory_gb(settings, base)),
		_compact(cluster.memory_gb if cluster != null else 0.0)], OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	_preview.add_child(OsStyle.label("Calcul : %s PF-jours · %d jour(s) · données %s · total prévu %s" % [
		_compact(plan.compute_pf_days(base)), days, Money.format(plan.data_cost_cents(settings)),
		Money.format(plan.total_cost_on(settings, cluster, base))], OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	var model: ModelSpec = LabModelFactory.build(plan, base, &"preview", "Aperçu", _session.data, plan.contaminate)
	_preview.add_child(OsStyle.label("Scores prévus : %s · moyenne %.1f%s" % [_scores_text(model),
		Lab.average_score(model, _session.data), " (si personne ne remarque la triche)" if plan.contaminate else ""],
		OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
	var focus: TrainingFocus = settings.find_focus(plan.focus_id)
	for flavor: String in [focus.flavor_text if focus != null else "", cluster.flavor_text if cluster != null else ""]:
		if not flavor.is_empty():
			_preview.add_child(OsStyle.label(flavor, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	var error: String = company.lab.check(plan, company)
	if not error.is_empty():
		var warning: Label = OsStyle.label(error, OsStyle.SIZE_SMALL, OsStyle.DANGER, true)
		warning.name = "Warning"
		_preview.add_child(warning)
	if is_instance_valid(_start):
		_start.disabled = not error.is_empty()


func _models_card(lab: Lab) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Models"
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	rows.add_child(OsStyle.label("Modèles maison (à charger dans GPU Manager)", OsStyle.SIZE_BODY))
	for i: int in range(lab.models.size() - 1, -1, -1):
		var model: ModelSpec = lab.models[i]
		rows.add_child(OsStyle.label("%s · moyenne %.1f" % [model.name, Lab.average_score(model, _session.data)],
				OsStyle.SIZE_SMALL, OsStyle.ACCENT, true))
		rows.add_child(OsStyle.label(_scores_text(model), OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
		rows.add_child(OsStyle.label(model.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	return card


func _scores_text(model: ModelSpec) -> String:
	var values: Dictionary[StringName, float] = Lab.scores(model, _session.data)
	var parts: PackedStringArray = []
	for bench: BenchDef in _session.data.benches.all():
		parts.append("%s %.1f" % [bench.name, values[bench.id]])
	return " · ".join(parts)


func _on_start_pressed() -> void:
	var name_hint: int = _session.company.lab.next_number
	var error: String = _session.start_training(_form.plan())
	message.emit(error if not error.is_empty() else "Entraînement lancé : Overfit-%d est en route." % name_hint, not error.is_empty())


static func _compact(value: float) -> String:
	if value >= 1000.0:
		return "%s k" % ("%.0f" % (value / 1000.0))
	return "%.1f" % value if value < 10.0 else "%.0f" % value
