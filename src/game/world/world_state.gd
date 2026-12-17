class_name WorldState
extends RefCounted
## Où l'on était dans le monde au moment de sauvegarder : la zone et la place
## du joueur, la place de la voiture et ses bosses. Données pures, relues avec
## prudence (une sauvegarde ancienne n'en a pas).

var zone: StringName = WorldZones.GARAGE
var player_position: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var has_player: bool = false
var car_position: Vector3 = Vector3.ZERO
var car_yaw: float = 0.0
var car_dents: int = 0
var has_car: bool = false


func to_dict() -> Dictionary:
	var out: Dictionary = {"zone": String(zone)}
	if has_player:
		out["player"] = _place(player_position, player_yaw)
	if has_car:
		var car: Dictionary = _place(car_position, car_yaw)
		car["dents"] = car_dents
		out["car"] = car
	return out


static func from_dict(values: Dictionary) -> WorldState:
	var state: WorldState = WorldState.new()
	state.zone = StringName(str(values.get("zone", WorldZones.GARAGE)))
	var player: Variant = values.get("player")
	if player is Dictionary and _valid_place(player):
		state.has_player = true
		state.player_position = _position_of(player)
		state.player_yaw = float(player["yaw"])
	var car: Variant = values.get("car")
	if car is Dictionary and _valid_place(car):
		state.has_car = true
		state.car_position = _position_of(car)
		state.car_yaw = float(car["yaw"])
		state.car_dents = maxi(0, int(car.get("dents", 0)))
	return state


static func _place(at: Vector3, yaw: float) -> Dictionary:
	return {"x": at.x, "y": at.y, "z": at.z, "yaw": yaw}


static func _valid_place(values: Dictionary) -> bool:
	for key: String in ["x", "y", "z", "yaw"]:
		var value: Variant = values.get(key)
		if not (value is float or value is int) or not is_finite(float(value)):
			return false
	return true


static func _position_of(values: Dictionary) -> Vector3:
	return Vector3(float(values["x"]), float(values["y"]), float(values["z"]))
