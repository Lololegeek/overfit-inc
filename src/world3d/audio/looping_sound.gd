class_name LoopingSound
extends Node3D
## Son en boucle qui ne joue que lorsque son nœud est affiché : la rue cachée
## (on est au garage) se tait. Positionnel (feu, musique) ou partout (rumeur
## de la ville).

var sound: StringName
var positional: bool = true
var volume_db: float = 0.0
## Distance au-delà de laquelle un son positionnel s'éteint.
var reach: float = 15.0
## Coupé à la demande (le moteur d'une voiture garée).
var enabled: bool = true
var _player: Node


static func create(sound_name: StringName, is_positional: bool, volume: float, max_reach: float = 15.0) -> LoopingSound:
	var loop: LoopingSound = LoopingSound.new()
	loop.name = "Sound_%s" % sound_name
	loop.sound = sound_name
	loop.positional = is_positional
	loop.volume_db = volume
	loop.reach = max_reach
	return loop


func _ready() -> void:
	var audio: AudioStream = SoundLibrary.stream(sound)
	if audio == null:
		return
	if positional:
		var spatial: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		spatial.stream = audio
		spatial.volume_db = volume_db
		spatial.max_distance = reach
		spatial.unit_size = reach * 0.25
		_player = spatial
	else:
		var flat: AudioStreamPlayer = AudioStreamPlayer.new()
		flat.stream = audio
		flat.volume_db = volume_db
		_player = flat
	add_child(_player)
	_sync()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync()


func set_enabled(on: bool) -> void:
	enabled = on
	_sync()


## Hauteur du son (1 : d'origine) ; le moteur monte avec la vitesse.
func set_pitch(pitch: float) -> void:
	if _player != null:
		_player.set("pitch_scale", clampf(pitch, 0.25, 4.0))


func is_playing() -> bool:
	return _player != null and _player.get("playing")


func _sync() -> void:
	if _player == null:
		return
	var wanted: bool = enabled and is_visible_in_tree()
	if wanted == bool(_player.get("playing")):
		return
	if wanted:
		# Départ au hasard dans la boucle : deux feux voisins ne sont pas en phase.
		var length: float = (_player.get("stream") as AudioStream).get_length()
		_player.call("play", randf() * length)
	else:
		_player.call("stop")
