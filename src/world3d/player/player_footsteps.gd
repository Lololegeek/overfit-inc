class_name PlayerFootsteps
extends Node
## Bruits de pas du joueur : un pas tous les STEP_LENGTH mètres parcourus au
## sol, en variant le son et un peu la hauteur pour ne pas sonner mécanique.

const STEP_LENGTH: float = 0.72
const SOUNDS: Array[StringName] = [&"step_a", &"step_b", &"step_c"]
## Réglé pour sonner au niveau de la rumeur de la rue (StreetBuilder.AMBIENCE_DB),
## le claquement du talon passant au-dessus.
const VOLUME_DB: float = -8.0

var _player: AudioStreamPlayer
var _walked: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last: int = -1
## Nombre de pas joués (pour les tests).
var steps: int = 0


func _ready() -> void:
	name = "Footsteps"
	_player = AudioStreamPlayer.new()
	_player.volume_db = VOLUME_DB
	add_child(_player)


## `distance` : mètres parcourus depuis l'appel précédent, `grounded` : le
## joueur marche au sol (pas en voiture, pas assis, pas en l'air).
func advance(distance: float, grounded: bool) -> void:
	if not grounded or distance <= 0.0001:
		_walked = minf(_walked, STEP_LENGTH * 0.6)
		return
	_walked += distance
	if _walked >= STEP_LENGTH:
		_walked -= STEP_LENGTH
		_step()


func _step() -> void:
	steps += 1
	var index: int = _rng.randi_range(0, SOUNDS.size() - 1)
	if index == _last:
		index = (index + 1) % SOUNDS.size()
	_last = index
	var stream: AudioStream = SoundLibrary.stream(SOUNDS[index])
	if stream == null:
		return
	_player.stream = stream
	_player.pitch_scale = _rng.randf_range(0.9, 1.1)
	_player.play()
