class_name BuildPlanner
extends RefCounted
## Configurateur : quel plan pour quelle machine, quels composants par défaut,
## combien ça coûte, et pourquoi deux pièces refusent de vivre ensemble.


## La tour jusqu'à deux cartes, le châssis 4U au-delà ou pour le matériel de datacenter.
static func default_form(gpu: GpuSpec, count: int) -> StringName:
	return BlueprintDef.FORM_PC if count <= 2 and gpu.segment != GpuSpec.Segment.DATACENTER else BlueprintDef.FORM_SERVER


static func can_use(settings: WorkshopSettings, form: StringName, count: int) -> bool:
	var plan: BlueprintDef = settings.blueprint(form)
	return plan != null and count >= 1 and count <= plan.max_gpus()


static func watts(settings: WorkshopSettings, gpu: GpuSpec, count: int, picks: Dictionary[StringName, StringName]) -> float:
	var total: float = settings.base_watts + (gpu.power_watts * count if gpu != null else 0.0)
	for kind: StringName in picks:
		var part: ComponentDef = settings.find(picks[kind])
		if part != null:
			total += part.watts
	return total


## Les composants conseillés : corrects et pas trop chers, alimentation assez forte.
static func default_picks(settings: WorkshopSettings, plan: BlueprintDef, gpu: GpuSpec, count: int) -> Dictionary[StringName, StringName]:
	var picks: Dictionary[StringName, StringName] = {}
	for kind: StringName in settings.kinds_of(plan):
		var best: ComponentDef = null
		for part: ComponentDef in settings.parts_for(plan.form, kind):
			if part.fail > 1.0 or part.doa > 0.0 or not problem_with(settings, part, gpu, count, picks).is_empty():
				continue
			if best == null or part.price_cents < best.price_cents:
				best = part
		if best == null:
			best = settings.parts_for(plan.form, kind)[-1]
		picks[kind] = best.id
	return picks


static func price_cents(settings: WorkshopSettings, picks: Dictionary[StringName, StringName]) -> int:
	var total: int = 0
	for kind: StringName in picks:
		var part: ComponentDef = settings.find(picks[kind])
		if part != null:
			total += part.price_cents
	return total


## Risque de panne de la machine, avant les bêtises de montage.
static func fail_factor(settings: WorkshopSettings, picks: Dictionary[StringName, StringName]) -> float:
	var factor: float = 1.0
	for kind: StringName in picks:
		var part: ComponentDef = settings.find(picks[kind])
		if part != null:
			factor *= part.fail
	return factor


## Pourquoi `part` ne va pas avec les autres choix (vide si tout va bien).
static func problem_with(settings: WorkshopSettings, part: ComponentDef, gpu: GpuSpec, count: int,
		picks: Dictionary[StringName, StringName]) -> String:
	if part.kind == &"psu":
		var others: Dictionary[StringName, StringName] = picks.duplicate()
		others.erase(&"psu")
		var needed: float = watts(settings, gpu, count, others) * settings.psu_margin
		if part.power < needed:
			return "Trop faible : il faut au moins %d W." % ceili(needed)
	for kind: StringName in picks:
		var other: ComponentDef = settings.find(picks[kind])
		if other == null or other.kind == part.kind:
			continue
		if not part.socket.is_empty() and not other.socket.is_empty() and part.socket != other.socket:
			return "Socket %s : ne va pas avec %s (%s)." % [part.socket, other.name, other.socket]
		if not part.ram.is_empty() and not other.ram.is_empty() and part.ram != other.ram:
			return "%s : ne va pas avec %s (%s)." % [part.ram, other.name, other.ram]
	return ""


## Premier problème de toute la configuration (vide si on peut commander).
static func problem(settings: WorkshopSettings, plan: BlueprintDef, gpu: GpuSpec, count: int, picks: Dictionary[StringName, StringName]) -> String:
	for kind: StringName in settings.kinds_of(plan):
		var part: ComponentDef = settings.find(picks.get(kind, &""))
		if part == null or part.kind != kind or not part.fits_form(plan.form):
			return "Il manque une pièce à la liste."
		var issue: String = problem_with(settings, part, gpu, count, picks)
		if not issue.is_empty():
			return "%s · %s" % [part.name, issue]
	return ""
