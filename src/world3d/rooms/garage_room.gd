class_name GarageRoom
extends Node3D
## Racine du garage : habille ses modèles de l'atelier Blender avec les matières
## partagées du jeu (ils sont instanciés tels quels dans la scène).


var window: GarageWindow = GarageWindow.new()


func _ready() -> void:
	PropMaterials.dress(self)
	# La vitre grise du modèle laisse la place à une vraie vue, et au soleil.
	(get_node("WindowGlass") as Node3D).visible = false
	add_child(window)


## La lumière du jour suit l'horloge du jeu.
func apply_clock(clock: GameClock) -> void:
	window.apply_hour(clock.day_fraction() * GameClock.HOURS_PER_DAY)
