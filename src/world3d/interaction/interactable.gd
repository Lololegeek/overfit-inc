class_name Interactable
extends Area3D
## Zone que le joueur peut viser et activer (touche E). L'activation est publiée
## sur EventBus.interaction_requested ; le jeu décide quoi faire selon `action`.

const INTERACTION_LAYER: int = 1 << 1

## Identifiant de l'action, par exemple &"sleep" ou &"use_computer".
@export var action: StringName = &""
## Texte affiché quand le joueur vise l'objet, par exemple "Dormir".
@export var prompt: String = ""
## Point de vue optionnel (position et orientation de la tête) pour les actions
## qui déplacent la caméra, comme s'asseoir au bureau.
@export var view_anchor: Node3D


func _ready() -> void:
	collision_layer = INTERACTION_LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true


func interact() -> void:
	EventBus.interaction_requested.emit(action, self)
