class_name TouchInput
extends RefCounted
## Outils communs aux commandes tactiles : quand les afficher, et comment
## simuler une action du jeu (touche E, Échap...) depuis un doigt.


## Commandes tactiles sur téléphone et tablette, et dans le casque, où un doigt
## appuie aussi sur les écrans. Sur ordinateur, on peut les essayer en activant
## « émuler le toucher avec la souris » dans le projet.
static func is_enabled() -> bool:
	return VrMode.active or OS.has_feature("mobile") or bool(ProjectSettings.get_setting(
			"input_devices/pointing/emulate_touch_from_mouse", false))


## Envoie l'action comme si sa touche était enfoncée ou relâchée : les scripts
## qui écoutent `is_action_pressed` la reçoivent comme au clavier.
static func send_action(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


## Index du doigt d'un événement tactile, ou -1 si ce n'en est pas un.
static func finger(event: InputEvent) -> int:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		return touch.index
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null:
		return drag.index
	return -1
