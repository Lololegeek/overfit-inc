extends Node3D
## Scène de démarrage : le garage de départ en vue orbitale, la version du build
## et l'état de chargement des données du jeu (y compris dans un build exporté).

const ERROR_COLOR: Color = Color(0.95, 0.45, 0.4)

@onready var _version_label: Label = $Hud/VersionLabel
@onready var _data_label: Label = $Hud/DataLabel


func _ready() -> void:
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
