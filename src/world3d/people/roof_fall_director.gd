class_name RoofFallDirector
extends Node3D
## De temps en temps, quand le joueur est dans la rue, fait tomber quelqu'un
## d'un toit devant lui (RoofFaller), parfois sur la voiture garée. Une seule
## chute à la fois. Enfant de la rue : tout est dans son repère.

## Distance maximale (à plat) entre la voiture et le toit d'où l'on saute.
const CAR_REACH: float = 13.0

var _falls: RoofFallDef
var _catalog: PeopleCatalog
var _spots: Array[RoofFallPlan.Spot] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _wait: float = 0.0
var _current: RoofFaller


func setup(street: StreetDef, catalog: PeopleCatalog) -> void:
	name = "RoofFalls"
	_catalog = catalog
	_falls = catalog.falls
	_spots = RoofFallPlan.spots(street.buildings)
	_rng.randomize()
	_wait = RoofFallPlan.next_delay(_falls, _rng)


func _process(delta: float) -> void:
	if _falls == null or not is_visible_in_tree():
		return
	if is_instance_valid(_current):
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var started: RoofFaller = start(to_local(camera.global_position),
			global_basis.inverse() * -camera.global_basis.z)
	# Personne de bien placé : on réessaie un peu plus tard.
	_wait = RoofFallPlan.next_delay(_falls, _rng) if started != null else 3.0


## Lance une chute vue depuis `eye` (repère de la rue), ou null si aucun toit
## n'est bien placé.
func start(eye: Vector3, forward: Vector3) -> RoofFaller:
	var car: OverfitCar = _parked_car()
	var spot: RoofFallPlan.Spot = null
	if car != null and _rng.randf() < _falls.car_chance:
		var onto: RoofFallPlan.Spot = RoofFallPlan.onto(_spots, to_local(car.roof_point()), CAR_REACH)
		if onto != null:
			spot = RoofFallPlan.choose([onto], eye, forward, _falls, _rng)
	if spot == null:
		car = null
		spot = RoofFallPlan.choose(_spots, eye, forward, _falls, _rng)
	if spot == null:
		return null
	var look: PersonLook = _catalog.find(_falls.looks[_rng.randi() % _falls.looks.size()])
	if look == null:
		return null
	var faller: RoofFaller = RoofFaller.new()
	faller.setup(look, spot, _falls.shouts[_rng.randi() % _falls.shouts.size()],
			_falls.lines[_rng.randi() % _falls.lines.size()])
	faller.target_car = car
	add_child(faller)
	_current = faller
	return faller


## La voiture de la boîte si elle est garée dans la rue (pas en train de rouler).
func _parked_car() -> OverfitCar:
	if not is_inside_tree():
		return null
	var car: OverfitCar = get_tree().get_first_node_in_group(OverfitCar.GROUP) as OverfitCar
	if car == null or car.driving or not car.is_visible_in_tree():
		return null
	return car
