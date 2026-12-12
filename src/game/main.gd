extends Node3D
## Scène de démarrage : valide le rendu 3D Compatibility, affiche la version du
## build et vérifie que les données du jeu se chargent (y compris dans un build
## exporté). Sera remplacée par le bureau et la salle serveurs (M8).

const CAMERA_POSITION: Vector3 = Vector3(4.5, 3.0, 5.5)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 1.0, 0.0)
const ERROR_COLOR: Color = Color(0.95, 0.45, 0.4)

@onready var _camera: Camera3D = $Camera
@onready var _version_label: Label = $Hud/VersionLabel
@onready var _data_label: Label = $Hud/DataLabel


func _ready() -> void:
	_camera.look_at_from_position(CAMERA_POSITION, CAMERA_TARGET)
	_version_label.text = BuildInfo.display_label()
	_show_data_status(GameData.load_all())


func _show_data_status(data: GameData) -> void:
	if data.is_valid():
		_data_label.text = "Données : %s" % data.summary()
		return
	for error: String in data.errors():
		push_error(error)
	_data_label.text = "Données invalides : %d erreur(s), voir la console." % data.errors().size()
	_data_label.add_theme_color_override("font_color", ERROR_COLOR)
