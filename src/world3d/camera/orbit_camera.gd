class_name OrbitCamera
extends Camera3D
## Caméra de visite autour d'un point : clic droit maintenu pour tourner,
## molette pour zoomer. Sert à inspecter les pièces avant l'arrivée du personnage.

@export var target: Vector3 = Vector3.ZERO
@export_range(0.5, 20.0) var distance: float = 5.0
@export_range(-89.0, 89.0) var pitch_degrees: float = -25.0
@export var yaw_degrees: float = 30.0
@export var min_distance: float = 1.0
@export var max_distance: float = 9.0
@export var rotate_speed: float = 0.25
@export var zoom_step: float = 0.4


func _ready() -> void:
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		yaw_degrees -= motion.relative.x * rotate_speed
		pitch_degrees = clampf(pitch_degrees - motion.relative.y * rotate_speed, -85.0, 10.0)
		_apply()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance - zoom_step)
			_apply()
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance + zoom_step)
			_apply()


func _apply() -> void:
	var orientation: Basis = Basis.from_euler(Vector3(deg_to_rad(pitch_degrees), deg_to_rad(yaw_degrees), 0.0))
	var offset: Vector3 = orientation * Vector3(0.0, 0.0, distance)
	look_at_from_position(target + offset, target)
