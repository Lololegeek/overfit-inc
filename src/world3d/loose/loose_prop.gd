class_name LooseProp
extends RigidBody3D
## Objet physique du monde : il tombe, roule, se fait bousculer par la voiture
## et le joueur, et on peut le ramasser (E) puis le lancer (E encore).

const GRAB_ACTION: StringName = &"grab_prop"
## Au-delà, c'est trop lourd pour être porté à bout de bras.
const MAX_CARRY_MASS: float = 25.0
## Couche physique des objets libres : le sol et les murs les arrêtent, la
## voiture les traverse en les poussant (voir CarBumper).
const LAYER: int = 1 << 2

var display_name: String = ""


static func create(def: LooseDef) -> LooseProp:
	var body: LooseProp = LooseProp.new()
	body.name = "Loose_%s" % String(def.prop.id).to_pascal_case()
	body.display_name = def.display_name
	body.mass = def.mass
	body.position = def.position
	body.rotation_degrees.y = def.rotation_y
	body.collision_layer = LAYER
	body.collision_mask = 1 | LAYER
	body.can_sleep = true
	body.continuous_cd = def.mass < 3.0
	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.friction = 0.7
	material.bounce = 0.35 if def.shape == &"sphere" else 0.1
	body.physics_material_override = material
	var visual: Node3D = PropBuilder.build(def.prop, Color(0, 0, 0, 0), false)
	visual.scale = Vector3.ONE * def.scale
	body.add_child(visual)
	var box: AABB = visual_bounds(visual)
	var shape: CollisionShape3D = CollisionShape3D.new()
	if def.shape == &"sphere":
		var sphere: SphereShape3D = SphereShape3D.new()
		sphere.radius = maxf(box.size.x, box.size.y) * 0.5
		shape.shape = sphere
	else:
		var cube: BoxShape3D = BoxShape3D.new()
		cube.size = box.size
		shape.shape = cube
	shape.position = box.get_center()
	body.add_child(shape)
	var grab: Interactable = Interactable.new()
	grab.name = "Grab"
	grab.action = GRAB_ACTION
	grab.prompt = "Prendre %s" % def.display_name if def.mass <= MAX_CARRY_MASS else "Pousser %s" % def.display_name
	var area_shape: CollisionShape3D = CollisionShape3D.new()
	var area_box: BoxShape3D = BoxShape3D.new()
	area_box.size = box.size * 1.15 + Vector3.ONE * 0.05
	area_shape.shape = area_box
	area_shape.position = box.get_center()
	grab.add_child(area_shape)
	body.add_child(grab)
	return body


func can_carry() -> bool:
	return mass <= MAX_CARRY_MASS


## Boîte englobante du visuel (repère du corps), meshes des modèles compris.
static func visual_bounds(visual: Node3D) -> AABB:
	var result: AABB = AABB()
	var first: bool = true
	for node: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		if instance.mesh == null:
			continue
		var local: Transform3D = _relative_transform(instance, visual)
		var box: AABB = visual.transform * local * instance.mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	if first:
		return AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.5, 0.5))
	return result


static func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var transform_: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			transform_ = (current as Node3D).transform * transform_
		current = current.get_parent()
	return transform_
