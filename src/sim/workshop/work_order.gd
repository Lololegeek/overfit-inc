class_name WorkOrder
extends RefCounted
## Un montage en cours sur l'établi : les pièces choisies, celles qui sont
## posées, vissées ou oubliées, et l'essai de mise sous tension. Les règles
## sont ici ; l'établi en 3D (souris, doigt ou mains en VR) ne fait qu'appeler.

const KIND_MACHINE: StringName = &"machine"
const KIND_ROBOT: StringName = &"robot"

var id: int
var kind: StringName = KIND_MACHINE
var plan: BlueprintDef
var settings: WorkshopSettings
var gpu: GpuSpec
var gpu_count: int = 0
var site_id: StringName
## Gamme de robots dont c'est le prototype.
var line_id: int = 0
var title: String
var picks: Dictionary[StringName, StringName] = {}
var price_cents: int = 0
## Essai réussi : on peut refermer et livrer.
var tested: bool = false
## Essais ratés, pour les moqueries.
var failed_tests: int = 0
## Pièces mortes dans leur carton, découvertes à l'essai.
var dead: Array[StringName] = []
var _mounts: Array[MountDef] = []
var _by_id: Dictionary[StringName, MountDef] = {}
## Pièces posées → points de fixation déjà faits.
var _placed: Dictionary[StringName, Array] = {}
## Quantité de pâte pressée, de 0 à 1, par emplacement.
var _amounts: Dictionary[StringName, float] = {}


## Prépare la liste des emplacements ; à appeler une fois plan et GPU connus.
func open() -> void:
	_mounts = plan.mounts(gpu_count)
	_by_id.clear()
	for mount: MountDef in _mounts:
		_by_id[mount.id] = mount


func mounts() -> Array[MountDef]:
	return _mounts


func mount(mount_id: StringName) -> MountDef:
	return _by_id.get(mount_id)


## Modèle 3D d'une pièce, posée ou encore sur l'établi.
func model_of(target: MountDef, placed: bool = false) -> String:
	if placed and not target.placed_model.is_empty():
		return target.placed_model
	if not target.model.is_empty():
		return target.model
	if target.gpu_index > 0:
		return settings.gpu_model(gpu) if gpu != null else ""
	var part: ComponentDef = settings.find(picks.get(target.kind, &""))
	return part.model if part != null else ""


func base_model() -> String:
	if not plan.base_model.is_empty():
		return plan.base_model
	var part: ComponentDef = settings.find(picks.get(plan.base_kind, &""))
	return part.model if part != null else ""


## Nom affiché : celui du composant choisi, sinon celui de l'emplacement.
func name_of(target: MountDef) -> String:
	if target.gpu_index > 0 and gpu != null:
		return gpu.name
	var part: ComponentDef = settings.find(picks.get(target.kind, &""))
	return part.name if part != null else target.label


func note_of(target: MountDef) -> String:
	if target.gpu_index > 0 and gpu != null:
		return gpu.flavor_text
	var part: ComponentDef = settings.find(picks.get(target.kind, &""))
	return part.flavor_text if part != null else target.hint


# --- Montage ------------------------------------------------------------------

func is_placed(mount_id: StringName) -> bool:
	return _placed.has(mount_id)


## Posée et fixée : plus rien à faire dessus.
func is_done(mount_id: StringName) -> bool:
	var target: MountDef = mount(mount_id)
	if target == null or not is_placed(mount_id):
		return false
	return (_placed[mount_id] as Array).size() >= target.points.size()


func point_done(mount_id: StringName, index: int) -> bool:
	return is_placed(mount_id) and (_placed[mount_id] as Array).has(index)


func amount(mount_id: StringName) -> float:
	return _amounts.get(mount_id, 0.0)


## Ce qui empêche de poser la pièce maintenant (vide si on peut).
func blocker(mount_id: StringName) -> String:
	var target: MountDef = mount(mount_id)
	if target == null:
		return "Cette pièce n'est pas du montage."
	if is_placed(mount_id):
		return "Déjà en place."
	if target.last and not tested:
		return "D'abord l'essai : on ne referme pas une machine qui n'a jamais démarré."
	for other: StringName in target.after:
		if not is_done(other):
			return "Il faut d'abord finir : %s." % mount(other).label.to_lower()
	for covering: MountDef in _mounts:
		if covering.over.has(mount_id) and is_placed(covering.id):
			return "%s est posé par-dessus. Retirez-le d'abord." % covering.label
	return ""


func place(mount_id: StringName) -> bool:
	if not blocker(mount_id).is_empty():
		return false
	_placed[mount_id] = []
	return true


## Fait un point de fixation (une vis, un clic). Vrai si ça avance.
func fasten(mount_id: StringName, index: int) -> bool:
	var target: MountDef = mount(mount_id)
	if target == null or not is_placed(mount_id) or index < 0 or index >= target.points.size() or point_done(mount_id, index):
		return false
	(_placed[mount_id] as Array).append(index)
	return true


## Presse la seringue ; `finish` quand on relâche.
func squeeze(mount_id: StringName, added: float, finish: bool = false) -> void:
	if not is_placed(mount_id) or is_done(mount_id):
		return
	_amounts[mount_id] = clampf(amount(mount_id) + added, 0.0, 1.0)
	if finish and amount(mount_id) > 0.04 or amount(mount_id) >= 1.0:
		fasten(mount_id, 0)


## Retire une pièce et tout ce qui repose dessus. Rend les emplacements vidés.
func remove(mount_id: StringName) -> Array[StringName]:
	var removed: Array[StringName] = []
	if not is_placed(mount_id):
		return removed
	for other: MountDef in _mounts:
		if is_placed(other.id) and (other.after.has(mount_id) or other.over.has(mount_id) or other.parent == mount_id or other.last):
			if other.id != mount_id:
				removed.append_array(remove(other.id))
	if is_placed(mount_id):
		_placed.erase(mount_id)
		_amounts.erase(mount_id)
		removed.append(mount_id)
	tested = false
	return removed


# --- Avancement ---------------------------------------------------------------

## Part faite, de 0 à 1 (chaque pièce compte autant que chaque vis).
func progress() -> float:
	var total: int = 0
	var made: int = 0
	for target: MountDef in _mounts:
		total += 1 + target.points.size()
		if is_placed(target.id):
			made += 1 + (_placed[target.id] as Array).size()
	return float(made) / float(maxi(total, 1))


## Prochaine étape conseillée, ou null si tout est fait.
func next_mount() -> MountDef:
	for target: MountDef in _mounts:
		if is_placed(target.id) and not is_done(target.id):
			return target
	for target: MountDef in _mounts:
		if not is_placed(target.id) and blocker(target.id).is_empty():
			return target
	return null


## Tout ce qui est obligatoire est en place : on peut appuyer sur le gros bouton.
func can_test() -> bool:
	if tested:
		return false
	for target: MountDef in _mounts:
		if not target.last and not target.forgettable and not is_done(target.id):
			return false
	return true


func can_deliver() -> bool:
	if not tested:
		return false
	for target: MountDef in _mounts:
		if not is_done(target.id):
			return false
	return true


## Mise sous tension. Une pièce morte est démontée et échangée ; ce qui
## recouvrait un oubli est retiré, pour pouvoir réparer.
func run_test(rng: RngService) -> TestReport:
	var report: TestReport = TestReport.new()
	for target: MountDef in _mounts:
		if target.forgettable and not is_done(target.id):
			report.add(target.id, target.fault)
			for covering: MountDef in _mounts:
				if covering.over.has(target.id) and is_placed(covering.id):
					report.returned.append_array(remove(covering.id))
	if report.passed():
		for mount_id: StringName in dead.duplicate():
			report.add(mount_id, settings.line(&"dead", rng).replace("{part}", name_of(mount(mount_id))))
			dead.erase(mount_id)
			report.returned.append_array(remove(mount_id))
	if report.passed():
		tested = true
		report.lines.append(settings.line(&"robot_success" if kind == KIND_ROBOT else &"success", rng))
		for target: MountDef in _mounts:
			if target.is_squeezed() and amount(target.id) > settings.paste_high:
				report.lines.append(settings.line(&"paste_high", rng))
				break
			if target.is_squeezed() and amount(target.id) < settings.paste_low:
				report.lines.append(settings.line(&"paste_low", rng))
				break
	else:
		failed_tests += 1
	return report


## Risque de panne final : composants, puis soin apporté à la pâte thermique.
func fail_factor() -> float:
	var factor: float = BuildPlanner.fail_factor(settings, picks)
	for target: MountDef in _mounts:
		if target.is_squeezed() and is_placed(target.id):
			if amount(target.id) > settings.paste_high:
				factor *= settings.paste_fail_high
			elif amount(target.id) < settings.paste_low:
				factor *= settings.paste_fail_low
	return factor


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var parts: Dictionary = {}
	for key: StringName in picks:
		parts[String(key)] = String(picks[key])
	var placed: Dictionary = {}
	for key: StringName in _placed:
		placed[String(key)] = _placed[key].duplicate()
	var amounts: Dictionary = {}
	for key: StringName in _amounts:
		amounts[String(key)] = _amounts[key]
	var broken: Array[String] = []
	for key: StringName in dead:
		broken.append(String(key))
	return {
		"id": id, "kind": String(kind), "plan": String(plan.id), "gpu": String(gpu.id) if gpu != null else "",
		"gpu_count": gpu_count, "site_id": String(site_id), "line_id": line_id, "title": title, "picks": parts,
		"price_cents": price_cents, "tested": tested, "failed_tests": failed_tests, "dead": broken,
		"placed": placed, "amounts": amounts,
	}


## Null si le plan ou le GPU n'existe plus.
static func from_dict(data: Dictionary, workshop: WorkshopSettings, gpus: GpuCatalog) -> WorkOrder:
	var order: WorkOrder = WorkOrder.new()
	order.settings = workshop
	order.plan = workshop.blueprint(SaveRead.id(data, "plan"))
	order.gpu = gpus.find(SaveRead.id(data, "gpu"))
	order.gpu_count = SaveRead.int_of(data, "gpu_count")
	order.kind = SaveRead.id(data, "kind")
	if order.plan == null or (order.kind == KIND_MACHINE and order.gpu == null):
		return null
	order.id = SaveRead.int_of(data, "id")
	order.site_id = SaveRead.id(data, "site_id")
	order.line_id = SaveRead.int_of(data, "line_id")
	order.title = SaveRead.text(data, "title", order.plan.name)
	order.price_cents = SaveRead.int_of(data, "price_cents")
	order.tested = SaveRead.bool_of(data, "tested")
	order.failed_tests = SaveRead.int_of(data, "failed_tests")
	order.picks = BuildPlanner.default_picks(workshop, order.plan, order.gpu, order.gpu_count)
	var parts: Dictionary = SaveRead.dict(data, "picks")
	for key: String in parts:
		if workshop.find(StringName(str(parts[key]))) != null:
			order.picks[StringName(key)] = StringName(str(parts[key]))
	order.open()
	for mount_id: String in SaveRead.texts(data, "dead"):
		if order.mount(StringName(mount_id)) != null:
			order.dead.append(StringName(mount_id))
	var placed: Dictionary = SaveRead.dict(data, "placed")
	for key: String in placed:
		if order.mount(StringName(key)) == null or not placed[key] is Array:
			continue
		var made: Array = []
		for index: Variant in placed[key] as Array:
			made.append(int(index))
		order._placed[StringName(key)] = made
	var amounts: Dictionary = SaveRead.dict(data, "amounts")
	for key: String in amounts:
		order._amounts[StringName(key)] = float(amounts[key])
	return order
