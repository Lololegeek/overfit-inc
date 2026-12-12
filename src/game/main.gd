extends Node3D
## Scène de démarrage (M0) : valide le rendu 3D Compatibility et affiche
## la version du build. Sera remplacée par le bureau et la salle serveurs (M8).

const CAMERA_POSITION: Vector3 = Vector3(4.5, 3.0, 5.5)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 1.0, 0.0)

@onready var _camera: Camera3D = $Camera
@onready var _version_label: Label = $Hud/VersionLabel


func _ready() -> void:
	_camera.look_at_from_position(CAMERA_POSITION, CAMERA_TARGET)
	_version_label.text = BuildInfo.display_label()
