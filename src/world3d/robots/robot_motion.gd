class_name RobotMotion
extends RefCounted
## Animation d'un modèle de robot (`RobotModel`) selon son allure : rotors du
## drone, petit roulis de l'aspirateur, bras articulé, pattes qui marchent.
## Partagée par les robots de la rue et ceux du garage.


## `still` : le robot est arrêté (il parle) et ne balance pas les pattes.
static func animate(body: Node3D, look: StringName, clock: float, speed: float, still: bool = false) -> void:
	match look:
		&"drone":
			for rotor: Node in body.find_children("Rotor", "MeshInstance3D", true, false):
				(rotor as Node3D).rotation.y = clock * 40.0
			body.rotation.z = sin(clock * 1.3) * 0.06
		&"wheels":
			body.position.y = absf(sin(clock * 9.0)) * 0.005
		&"arm":
			var arm: Node3D = body.get_node_or_null("Arm") as Node3D
			if arm != null:
				arm.rotation.y = sin(clock * 0.8) * 0.9
				arm.rotation.x = sin(clock * 1.1) * 0.25
		_:
			var swing: float = 0.0 if still else sin(clock * speed * 5.0) * 0.45
			for leg: Node in body.find_children("Leg*", "Node3D", true, false):
				(leg as Node3D).rotation.x = swing if leg.name.begins_with("LegL") else -swing
			for arm: Node in body.find_children("Arm?", "Node3D", true, false):
				(arm as Node3D).rotation.x = -swing * 0.6 if arm.name == "ArmL" else swing * 0.6
			body.position.y = absf(sin(clock * speed * 5.0)) * 0.03
