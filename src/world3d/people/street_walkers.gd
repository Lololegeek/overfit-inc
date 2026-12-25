class_name StreetWalkers
extends Node3D
## Les passants de la rue (StreetWalker) : créés au chargement, animés tant
## que la rue est affichée. Enfant de la rue : tout est dans son repère.

## Taille du gadget dans la main (les modèles sont à l'échelle de l'étagère).
const GADGET_SCALE: float = 1.7
const GADGET_LINES: Array[String] = [
	"Vous connaissez %s ? Ça me dit quand boire de l'eau. Je n'ai jamais aussi bien bu.",
	"%s a dit bonjour au chien. Le chien a répondu. On ne sait pas quoi.",
	"J'ai acheté %s pour ma mère. Elle lui parle plus qu'à moi.",
	"%s me rappelle mes rendez-vous, et en a pris un pour moi chez le coiffeur. Je n'avais rien demandé.",
	"Avec %s, je ne me perds plus. Enfin si, mais avec quelqu'un.",
]

var _walkers: Array[StreetWalker] = []


func setup(street: StreetDef, catalog: PeopleCatalog, seed_value: int = -1) -> void:
	name = "Walkers"
	var config: WalkerDef = catalog.walkers
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var lanes: SidewalkLanes = SidewalkLanes.plan(street, config)
	for index: int in config.count:
		var look: PersonLook = catalog.find(config.looks[index % config.looks.size()])
		var spot: Vector2 = lanes.random_spot(rng)
		if look == null or is_nan(spot.x):
			continue
		var walker: StreetWalker = StreetWalker.new()
		walker.setup(look, lanes, spot, 1.0 if rng.randf() < 0.5 else -1.0,
				rng.randf_range(config.min_speed, config.max_speed), config.lines, config.pause_rate, rng)
		walker.make_reactive(catalog.reactions)
		add_child(walker)
		_walkers.append(walker)
	_spawn_couriers(config.courier, catalog, lanes, rng)


func _spawn_couriers(courier: CourierDef, catalog: PeopleCatalog, lanes: SidewalkLanes,
		rng: RandomNumberGenerator) -> void:
	var look: PersonLook = catalog.find(courier.look)
	if look == null:
		return
	for index: int in courier.count:
		var spot: Vector2 = lanes.random_spot(rng)
		if is_nan(spot.x):
			continue
		var runner: StreetWalker = StreetWalker.new()
		runner.make_courier()
		runner.setup(look, lanes, spot, 1.0 if index % 2 == 0 else -1.0, courier.speed, courier.shouts, 0.0, rng)
		runner.make_reactive(catalog.reactions)
		runner.name = "Courier"
		add_child(runner, true)
		_walkers.append(runner)


## Des passants tiennent le gadget IA le plus vendu du joueur : un pour
## GADGETS_PER_WALKER ventes, au plus un tiers des passants (pas les livreurs).
const GADGETS_PER_WALKER: int = 150
var _gadget_signature: String = ""


func sync_gadgets(company: Company) -> void:
	var best: Gadget = null
	for gadget: Gadget in company.store.gadgets:
		if gadget.sold_total > 0 and (best == null or gadget.sold_total > best.sold_total):
			best = gadget
	var settings: GadgetSettings = company.data.consumer.gadgets
	var form: GadgetForm = settings.find_form(best.form_id) if best != null else null
	var strollers: Array[StreetWalker] = _walkers.filter(func(walker: StreetWalker) -> bool: return not walker.rush)
	var count: int = 0
	if form != null:
		count = clampi(1 + best.sold_total / GADGETS_PER_WALKER, 1, maxi(1, strollers.size() / 3))
	var signature: String = "%d:%s:%d" % [best.id if best != null else 0, ",".join(best.options) if best != null else "", count]
	if signature == _gadget_signature:
		return
	_gadget_signature = signature
	for index: int in strollers.size():
		if index < count:
			var model: Node3D = GadgetModel.build(form.look, form.color, best.options)
			model.scale = Vector3.ONE * GADGET_SCALE
			strollers[index].carry(model, gadget_lines(best.name))
		else:
			strollers[index].carry(null)


## Ce que disent les passants qui tiennent le gadget du joueur.
static func gadget_lines(gadget_name: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for line: String in GADGET_LINES:
		lines.append(line % gadget_name)
	return lines


## Passants qui tiennent un gadget.
func carriers() -> int:
	return _walkers.filter(func(walker: StreetWalker) -> bool: return walker.is_carrying()).size()


func walkers() -> Array[StreetWalker]:
	return _walkers


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var player: Vector3 = to_local(camera.global_position) if camera != null else Vector3(INF, 0, INF)
	for walker: StreetWalker in _walkers:
		walker.advance(delta, player)
