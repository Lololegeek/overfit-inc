class_name CarBumper
extends Area3D
## Pare-chocs de la voiture pour les objets libres (cônes, cartons, caddie) :
## la voiture ne s'arrête pas contre eux, elle les envoie valser dans son sens
## de marche, plus ou moins fort selon leur poids.

const MARGIN: Vector3 = Vector3(0.2, 0.1, 0.35)
const LIFT: float = 0.3


static func create(body_size: Vector3) -> CarBumper:
	var bumper: CarBumper = CarBumper.new()
	bumper.name = "Bumper"
	bumper.collision_layer = 0
	bumper.collision_mask = LooseProp.LAYER
	bumper.monitorable = false
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = body_size + MARGIN
	shape.shape = box
	shape.position = Vector3(0, body_size.y * 0.5, 0)
	bumper.add_child(shape)
	return bumper


## Pousse ce qui touche la voiture, qui roule à `velocity` (repère du monde).
func push(velocity: Vector3) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if speed < 0.3:
		return
	for body: Node3D in get_overlapping_bodies():
		var rigid: RigidBody3D = body as RigidBody3D
		if rigid == null:
			continue
		var away: Vector3 = rigid.global_position - global_position
		away.y = 0.0
		var target: Vector3 = velocity * 1.15 + away.normalized() * speed * 0.35 + Vector3.UP * speed * LIFT
		var change: Vector3 = target - rigid.linear_velocity
		if change.dot(velocity) > 0.0:
			rigid.apply_central_impulse(change * rigid.mass * 0.8)
			rigid.angular_velocity += Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2))
