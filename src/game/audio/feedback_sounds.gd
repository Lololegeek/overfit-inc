class_name FeedbackSounds
extends Node
## Retours sonores de l'interface : un son court quand une notification
## arrive, qu'un objectif tombe, qu'on encaisse, qu'une fenêtre du PC s'ouvre
## ou qu'une action échoue. Non positionnels, joués par un petit groupe de
## lecteurs réutilisés. Le même son ne repart pas deux fois de suite dans la
## même fraction de seconde (notification du HUD et du PC en même temps).

## Volume de chaque son, pour qu'ils sonnent à peu près aussi fort (dB).
const VOLUMES: Dictionary[StringName, float] = {
	&"ui_click": -6.0,
	&"ui_open": -14.0,
	&"ui_close": -15.0,
	&"notify": -9.0,
	&"cash": -5.0,
	&"goal": -6.0,
	&"trophy": -5.0,
	&"error": -16.0,
	&"unlock": -6.0,
	&"part_pick": -14.0,
	&"part_snap": -7.0,
	&"part_click": -9.0,
	&"part_press": -9.0,
	&"screw": -12.0,
	&"paste": -12.0,
	&"pc_on": -7.0,
	&"pc_fail": -8.0,
}
const PLAYERS: int = 6
const REPEAT_GAP_MS: int = 180

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last_played: Dictionary[StringName, int] = {}
## Sons joués, dans l'ordre (pour les tests).
var history: Array[StringName] = []


func _ready() -> void:
	name = "FeedbackSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in PLAYERS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: StringName) -> void:
	var now: int = Time.get_ticks_msec()
	if _last_played.has(sound) and now - _last_played[sound] < REPEAT_GAP_MS:
		return
	_last_played[sound] = now
	history.append(sound)
	if history.size() > 32:
		history.remove_at(0)
	var stream: AudioStream = SoundLibrary.stream(sound)
	if stream == null or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.volume_db = VOLUMES.get(sound, -8.0)
	player.pitch_scale = 1.0
	player.play()


## Son d'une notification du HUD, d'après son texte.
static func for_toast(text: String) -> StringName:
	var lower: String = text.to_lower()
	if lower.begins_with("nouvelle appli"):
		return &"unlock"
	if lower.begins_with("niveau "):
		return &"trophy"
	if lower.begins_with("objectif atteint"):
		return &"goal"
	if lower.begins_with("trophée"):
		return &"trophy"
	if lower.begins_with("+") or lower.contains("encaiss"):
		return &"cash"
	var kind: Array = HudToastCard.kind_of(text)
	if kind[2] == "!":
		return &"error"
	return &"notify"


## Son d'un message d'une appli du PC (réussite ou échec d'une action).
static func for_app_message(text: String, is_error: bool) -> StringName:
	if is_error:
		return &"error"
	var lower: String = text.to_lower()
	if lower.contains("signé") or lower.contains("vendu") or lower.contains("levé") or lower.contains("acheté"):
		return &"cash"
	return &"notify"
