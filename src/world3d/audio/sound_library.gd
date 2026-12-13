class_name SoundLibrary
extends RefCounted
## Sons du jeu (assets/audio/, synthétisés par tools/make_sounds.py) : un
## son se nomme par son fichier sans extension. Les sons « *_loop » bouclent
## (réglé dans leur fichier .import).

const ROOT: String = "res://assets/audio/%s.wav"

static var _streams: Dictionary[StringName, AudioStream] = {}


static func exists(sound: StringName) -> bool:
	return ResourceLoader.exists(ROOT % sound)


## Le son, chargé une seule fois ; null s'il manque.
static func stream(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	if not exists(sound):
		push_warning("Son introuvable : %s" % sound)
		return null
	var loaded: AudioStream = load(ROOT % sound) as AudioStream
	_streams[sound] = loaded
	return loaded


## Joue un son une fois à `at` (repère de `parent`), puis libère son lecteur.
static func play_at(parent: Node3D, sound: StringName, at: Vector3, volume_db: float = 0.0,
		reach: float = 30.0) -> AudioStreamPlayer3D:
	var audio: AudioStream = stream(sound)
	if audio == null or not parent.is_inside_tree():
		return null
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = audio
	player.volume_db = volume_db
	player.max_distance = reach
	player.position = at
	parent.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player
