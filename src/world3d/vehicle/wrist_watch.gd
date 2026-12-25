class_name WristWatch
extends Node3D
## La montre de plongée au poignet du joueur (`make_watch.py`) : ses aiguilles
## donnent l'heure du jeu. Se pose sur `VrHandSkin.cuff`, dans le casque comme
## au volant sur écran.

## Milieu du cadran dans le modèle.
const DIAL_AT: Vector3 = Vector3(0.0, 0.0306, 0.026)

var _hour_hand: Node3D = Node3D.new()
var _minute_hand: Node3D = Node3D.new()


func _init() -> void:
	name = "WristWatch"
	add_child(PartModel.create("vr/wrist_watch"))
	var dial: Node3D = Node3D.new()
	dial.position = DIAL_AT
	dial.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5)
	add_child(dial)
	dial.add_child(_hour_hand)
	dial.add_child(_minute_hand)
	_hour_hand.add_child(PartModel.create("vr/watch_hour_hand"))
	_minute_hand.add_child(PartModel.create("vr/watch_minute_hand"))
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `hours` : heure du jour, de 0 à 24.
func show_time(hours: float) -> void:
	_hour_hand.rotation.z = -TAU * fmod(hours, 12.0) / 12.0
	_minute_hand.rotation.z = -TAU * fmod(hours, 1.0)


## Place de la montre sur le poignet `cuff`. À droite on la retourne : midi reste
## en haut pour qui la lit.
static func placed(cuff: Transform3D, side: int) -> Transform3D:
	return cuff if side == 0 else cuff * Transform3D(Basis(Vector3.UP, PI), Vector3.BACK * DIAL_AT.z * 2.0)
