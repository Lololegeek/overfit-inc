class_name ServerRack3D
extends Node3D
## Baie 42U assemblée à partir des modèles modulaires : le châssis, puis chaque
## équipement de `layout` à son U, et des obturateurs sur les U libres.

const U_HEIGHT: float = 0.04445
const FIRST_U_HEIGHT: float = 0.1
## Distance entre le centre de la baie et le plan des rails avant (façade des équipements).
const FACE_OFFSET: float = 0.425

const CHASSIS: PackedScene = preload("res://assets/models/hardware/server_rack_42u.glb")
const BLANK: PackedScene = preload("res://assets/models/hardware/blank_panel_1u.glb")
const UNIT_SCENES: Dictionary[StringName, PackedScene] = {
	&"server_1u": preload("res://assets/models/hardware/server_1u.glb"),
	&"server_2u": preload("res://assets/models/hardware/server_2u.glb"),
	&"switch_1u": preload("res://assets/models/hardware/switch_1u.glb"),
	&"ups_3u": preload("res://assets/models/hardware/ups_3u.glb"),
}
const UNIT_HEIGHTS: Dictionary[StringName, int] = {
	&"server_1u": 1,
	&"server_2u": 2,
	&"switch_1u": 1,
	&"ups_3u": 3,
}

## U de départ (0 = bas) -> type d'équipement.
@export var layout: Dictionary[int, StringName] = {}


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	for child: Node in get_children():
		child.queue_free()
	add_child(CHASSIS.instantiate())
	var rack_layout: RackLayout = RackLayout.new()
	for start: int in layout:
		var kind: StringName = layout[start]
		if not UNIT_SCENES.has(kind):
			push_error("Équipement de baie inconnu : %s" % kind)
			continue
		var error: String = rack_layout.place(start, kind, UNIT_HEIGHTS[kind])
		if not error.is_empty():
			push_error(error)
			continue
		_add_unit(UNIT_SCENES[kind], start)
	for u: int in rack_layout.free_units():
		_add_unit(BLANK, u)
	PropMaterials.dress(self)


func _add_unit(scene: PackedScene, start_u: int) -> void:
	var unit: Node3D = scene.instantiate() as Node3D
	unit.position = Vector3(0.0, FIRST_U_HEIGHT + start_u * U_HEIGHT, FACE_OFFSET)
	add_child(unit)
