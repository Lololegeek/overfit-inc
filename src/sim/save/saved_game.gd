class_name SavedGame
extends RefCounted
## Partie relue depuis une sauvegarde.

var clock: GameClock
var company: Company
var saved_at: int = 0
## Place dans le monde 3D (vide pour une sauvegarde ancienne).
var world: Dictionary = {}
