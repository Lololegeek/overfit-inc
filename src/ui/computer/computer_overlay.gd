class_name ComputerOverlay
extends CanvasLayer
## Écran du PC quand le joueur est assis au bureau. Pour l'instant une page
## d'accueil : l'interface de gestion (contrats, serveurs, modèles) arrive en M2.

@onready var _clock_label: Label = %OsClock


func _ready() -> void:
	visible = false


func open(clock: GameClock) -> void:
	set_clock(clock)
	visible = true


func close() -> void:
	visible = false


func set_clock(clock: GameClock) -> void:
	_clock_label.text = clock.format()
