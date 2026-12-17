class_name AudioVolume
extends RefCounted
## Règle le volume général du jeu sur le bus Master. Zéro coupe le son
## (un -80 dB laisserait passer un souffle).

const MASTER_BUS: int = 0


static func apply(volume: float) -> void:
	var level: float = clampf(volume, 0.0, 1.0)
	AudioServer.set_bus_mute(MASTER_BUS, is_zero_approx(level))
	AudioServer.set_bus_volume_db(MASTER_BUS, linear_to_db(maxf(level, 0.0001)))
