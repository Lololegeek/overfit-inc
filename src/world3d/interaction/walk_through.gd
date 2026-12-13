class_name WalkThrough
extends Area3D
## Passage franchi à pied : quand le joueur y entre, l'action est publiée
## comme une interaction (EventBus.interaction_requested), sans touche à
## presser. Sert à la porte du fond du hall des locaux.

const PLAYER_LAYER: int = 1

@export var action: StringName = &""


static func create(action_name: StringName, position_value: Vector3, size: Vector3) -> WalkThrough:
	var area: WalkThrough = WalkThrough.new()
	area.action = action_name
	area.position = position_value
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	return area


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is FirstPersonPlayer and is_visible_in_tree():
		EventBus.interaction_requested.emit(action, self)
