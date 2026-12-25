class_name PersonBuilder
extends RefCounted
## Construit un personnage animé : le corps glb (squelette, vêtements, une
## coiffure par maillage Hair_*), recoloré selon son allure, qui joue une
## animation. Hors de l'écran, l'animation s'arrête ; au loin, il disparaît.

const MODELS: Dictionary[StringName, String] = {
	&"male": "res://assets/models/people/person_male.glb",
	&"female": "res://assets/models/people/person_female.glb",
}
const HAIR_PREFIX: String = "Hair_"
const BEARD: StringName = &"Hair_Beard"
const VISIBLE_RANGE: float = 45.0
## Bulle de ceux qui tiennent un poste, debout ou assis.
const BUBBLE_HEIGHT: float = 2.15
const BUBBLE_HEIGHT_LOW: float = 1.65
const COLLISION_RADIUS: float = 0.28
const COLLISION_HEIGHT: float = 1.75

static var _scenes: Dictionary[StringName, PackedScene] = {}


static func exists(body: StringName) -> bool:
	return MODELS.has(body) and ResourceLoader.exists(MODELS[body])


## Personnage prêt à poser (un nœud vide si le modèle manque). `solid` lui
## donne une collision pour qu'on ne le traverse pas.
static func build(look: PersonLook, animation: StringName, solid: bool = true) -> Node3D:
	var scene: PackedScene = _scene(look.body)
	if scene == null:
		var empty: Node3D = Node3D.new()
		empty.name = "Person_%s" % look.id
		return empty
	var root: Node3D = scene.instantiate() as Node3D
	root.name = "Person_%s" % look.id
	root.scale = Vector3.ONE * look.height
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D, look)
	var player: AnimationPlayer = animation_player(root)
	if player != null:
		play(player, animation)
		var enabler: VisibleOnScreenEnabler3D = VisibleOnScreenEnabler3D.new()
		enabler.name = "OnScreen"
		enabler.aabb = AABB(Vector3(-0.6, 0.0, -0.6), Vector3(1.2, 2.0, 1.2))
		root.add_child(enabler)
		enabler.enable_node_path = enabler.get_path_to(player)
	if solid:
		root.add_child(_collision())
	return root


## Pose des personnages (repère du parent) ; ceux qui ont des répliques
## deviennent des objets à viser comme les décors drôles.
static func place_all(parent: Node3D, people: Array[PersonDef], catalog: PeopleCatalog) -> void:
	if catalog == null:
		return
	for person: PersonDef in people:
		var look: PersonLook = catalog.find(person.look)
		if look == null:
			continue
		var node: Node3D = build(look, person.animation, not _seated(person.animation))
		node.position = person.position
		node.rotation_degrees.y = person.rotation_y
		parent.add_child(node, true)
		_make_reactive(node, person, catalog)
		if person.lines.is_empty():
			continue
		var area: Interactable = SceneKit.interactable(SceneKit.TALK_ACTION, person.prompt,
				person.position + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9))
		area.set_meta(SceneKit.LINES_META, person.lines)
		parent.add_child(area, true)


## Il réagit aux gestes du joueur (Reactive), sans quitter son poste.
static func _make_reactive(node: Node3D, person: PersonDef, catalog: PeopleCatalog) -> void:
	if catalog.reactions == null:
		return
	var standing: bool = not _seated(person.animation) and person.animation != &"Crouch_Idle"
	var bubble: SpeechBubble = SpeechLabel.make(BUBBLE_HEIGHT if standing else BUBBLE_HEIGHT_LOW)
	node.add_child(bubble)
	node.add_child(Reactive.for_person(node, catalog.reactions, bubble, true, standing))


static func _seated(animation: StringName) -> bool:
	return String(animation).begins_with("Sitting")


static func animation_player(root: Node) -> AnimationPlayer:
	return root.find_child("AnimationPlayer", true, false) as AnimationPlayer


## Joue une animation, décalée au hasard pour que deux personnages voisins ne
## bougent pas pareil. Les animations « _Loop » du pack arrivent en boucle et
## sans ce suffixe (import Godot).
static func play(player: AnimationPlayer, animation: StringName, offset: float = -1.0) -> void:
	if not player.has_animation(animation):
		return
	var clip: Animation = player.get_animation(animation)
	player.play(animation)
	var start: float = randf() * clip.length if offset < 0.0 else offset
	player.seek(minf(start, clip.length), true)


static func _scene(body: StringName) -> PackedScene:
	if _scenes.has(body):
		return _scenes[body]
	var scene: PackedScene = load(MODELS[body]) as PackedScene if exists(body) else null
	_scenes[body] = scene
	return scene


static func _dress(instance: MeshInstance3D, look: PersonLook) -> void:
	instance.visibility_range_end = VISIBLE_RANGE
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var part: String = String(instance.name).get_slice(".", 0)
	if part.begins_with(HAIR_PREFIX):
		instance.visible = StringName(part) == look.hair or (StringName(part) == BEARD and look.beard)
		_tint(instance, look.hair_color)
		return
	match part:
		"Body":
			_tint(instance, look.skin)
		"Shirt":
			_tint(instance, look.shirt)
		"Pants":
			_tint(instance, look.pants)
		"Shoes":
			_tint(instance, look.shoes)
		"Eyebrows":
			_tint(instance, look.hair_color)


static func _tint(instance: MeshInstance3D, color: Color) -> void:
	if instance.mesh == null or instance.mesh.get_surface_count() == 0:
		return
	var material: Material = instance.mesh.surface_get_material(0)
	if material != null:
		instance.set_surface_override_material(0, ModelCache.painted(material, color))


static func _collision() -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Collision"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = COLLISION_RADIUS
	capsule.height = COLLISION_HEIGHT
	shape.shape = capsule
	shape.position = Vector3(0, COLLISION_HEIGHT * 0.5, 0)
	body.add_child(shape)
	return body
