class_name Workshop
extends RefCounted
## L'atelier de l'entreprise : les montages en cours et ce que le joueur a
## déjà monté de ses mains (après quoi le stagiaire peut prendre le relais).
## C'est `Company` qui paie et range les machines finies.

const RNG_SALT: int = 0x7A11

var settings: WorkshopSettings
var orders: Array[WorkOrder] = []
## Machines finies par plan.
var built: Dictionary[StringName, int] = {}
var rng: RngService
var _next_id: int = 1


static func create(workshop: WorkshopSettings, seed_value: int) -> Workshop:
	var result: Workshop = Workshop.new()
	result.settings = workshop
	result.rng = RngService.new(seed_value ^ RNG_SALT)
	return result


func find(order_id: int) -> WorkOrder:
	for order: WorkOrder in orders:
		if order.id == order_id:
			return order
	return null


## Le montage posé sur l'établi (le premier de la liste).
func active() -> WorkOrder:
	return orders[0] if not orders.is_empty() else null


## Pose un autre montage sur l'établi.
func bring(order_id: int) -> void:
	var order: WorkOrder = find(order_id)
	if order != null:
		orders.erase(order)
		orders.push_front(order)


func is_full() -> bool:
	return orders.size() >= settings.max_orders


func order_for_line(line_id: int) -> WorkOrder:
	for order: WorkOrder in orders:
		if order.kind == WorkOrder.KIND_ROBOT and order.line_id == line_id:
			return order
	return null


## Places déjà promises aux machines en cours de montage.
func reserved_on(site_id: StringName) -> int:
	var count: int = 0
	for order: WorkOrder in orders:
		if order.kind == WorkOrder.KIND_MACHINE and order.site_id == site_id:
			count += 1
	return count


## On ne délègue que ce qu'on a déjà fait une fois soi-même.
func can_delegate(form: StringName) -> bool:
	return built.get(form, 0) > 0


func built_total() -> int:
	var total: int = 0
	for key: StringName in built:
		total += built[key]
	return total


## Ouvre un montage : les pièces arrivent, certaines déjà mortes.
func open_order(plan: BlueprintDef, picks: Dictionary[StringName, StringName], gpu: GpuSpec = null, count: int = 0) -> WorkOrder:
	var order: WorkOrder = WorkOrder.new()
	order.id = _next_id
	_next_id += 1
	order.settings = settings
	order.plan = plan
	order.gpu = gpu
	order.gpu_count = count
	order.picks = picks.duplicate()
	order.open()
	var struck: Array[StringName] = []
	for mount: MountDef in order.mounts():
		var part: ComponentDef = settings.find(picks.get(mount.kind, &""))
		if part != null and part.doa > 0.0 and not struck.has(part.kind) and rng.chance(part.doa):
			struck.append(part.kind)
			order.dead.append(mount.id)
	orders.append(order)
	return order


func close(order: WorkOrder, finished: bool) -> void:
	orders.erase(order)
	if finished:
		built[order.plan.id] = built.get(order.plan.id, 0) + 1


func to_dict() -> Dictionary:
	var raw: Array[Dictionary] = []
	for order: WorkOrder in orders:
		raw.append(order.to_dict())
	var made: Dictionary = {}
	for key: StringName in built:
		made[String(key)] = built[key]
	return {"orders": raw, "built": made, "next_id": _next_id, "rng": rng.to_dict()}


func load_dict(data: Dictionary, gpus: GpuCatalog) -> void:
	orders.clear()
	built.clear()
	for raw: Dictionary in SaveRead.dicts(data, "orders"):
		var order: WorkOrder = WorkOrder.from_dict(raw, settings, gpus)
		if order != null:
			orders.append(order)
	var made: Dictionary = SaveRead.dict(data, "built")
	for key: String in made:
		built[StringName(key)] = int(made[key])
	_next_id = SaveRead.int_of(data, "next_id", 1)
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
