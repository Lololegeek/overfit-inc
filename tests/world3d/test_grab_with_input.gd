extends GutTest
## Attraper et lancer comme un joueur : on se place devant un objet du garage,
## on le vise, puis on appuie sur la touche d'interaction (clavier ou bouton
## tactile), sans appeler le code du jeu directement.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D
var _player: FirstPersonPlayer


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	(_main.get_node("World") as WorldController).fades = false
	_player = _main.get_node("Player") as FirstPersonPlayer


func after_each() -> void:
	Input.action_release(InputActions.INTERACT)


## Se place à 95 cm de l'objet, face à lui, puis baisse les yeux jusqu'à le viser.
func _aim_at(item: LooseProp) -> bool:
	var flat: Vector3 = item.global_position
	flat.y = 0.0
	var from: Vector3 = flat + Vector3(0, 0, 0.95)
	_player.teleport(from, 0.0)
	await wait_physics_frames(3)
	for step: int in 60:
		if _player.get("_focused") == item.get_node("Grab"):
			return true
		_player.look(Vector2(0, 10))
		await wait_physics_frames(2)
	return false


func _press(touch: bool) -> void:
	if touch:
		TouchInput.send_action(InputActions.INTERACT, true)
		await wait_physics_frames(1)
		TouchInput.send_action(InputActions.INTERACT, false)
	else:
		var event: InputEventAction = InputEventAction.new()
		event.action = InputActions.INTERACT
		event.pressed = true
		Input.parse_input_event(event)
		await wait_physics_frames(1)
		event = event.duplicate() as InputEventAction
		event.pressed = false
		Input.parse_input_event(event)
	await wait_physics_frames(2)


func _light_item() -> LooseProp:
	await wait_physics_frames(20)
	for item: LooseProp in (_main.get_node("Garage/Loose") as LooseProps).items():
		if item.can_carry():
			return item
	return null


func test_grab_and_throw_with_the_interact_key() -> void:
	var item: LooseProp = await _light_item()
	assert_not_null(item)
	assert_true(await _aim_at(item), "L'objet se vise en regardant vers le bas.")
	await _press(false)
	assert_true(_player.grabber.is_holding(), "La touche d'interaction le prend.")
	var start: Vector3 = item.global_position
	await wait_physics_frames(20)
	await _press(false)
	assert_false(_player.grabber.is_holding(), "La même touche le lance.")
	await wait_physics_frames(20)
	assert_gt(item.global_position.distance_to(start), 1.0, "Il est parti droit devant.")


func test_grab_and_throw_with_the_touch_button() -> void:
	var item: LooseProp = await _light_item()
	assert_true(await _aim_at(item))
	await _press(true)
	assert_true(_player.grabber.is_holding(), "Le bouton tactile E le prend.")
	await wait_physics_frames(10)
	await _press(true)
	assert_false(_player.grabber.is_holding(), "Et le relance.")
