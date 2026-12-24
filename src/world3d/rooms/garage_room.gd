class_name GarageRoom
extends Node3D
## Racine du garage : habille ses modèles de l'atelier Blender avec les matières
## partagées du jeu (ils sont instanciés tels quels dans la scène).


func _ready() -> void:
	PropMaterials.dress(self)
