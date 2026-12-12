class_name DaylightCycle
extends DirectionalLight3D
## Soleil qui entre par la fenêtre : son intensité et sa couleur suivent l'heure
## in-game (nuit noire, aube orangée, plein jour, crépuscule).

const SUNRISE_HOUR: float = 6.5
const SUNSET_HOUR: float = 20.5
const DAY_ENERGY: float = 1.4
const NOON_COLOR: Color = Color(1.0, 0.95, 0.86)
const DAWN_COLOR: Color = Color(1.0, 0.62, 0.38)


## Intensité relative (0 à 1) du soleil pour une heure décimale.
static func intensity_at(hour: float) -> float:
	if hour <= SUNRISE_HOUR or hour >= SUNSET_HOUR:
		return 0.0
	var t: float = (hour - SUNRISE_HOUR) / (SUNSET_HOUR - SUNRISE_HOUR)
	return sin(t * PI)


func apply_clock(clock: GameClock) -> void:
	var hour: float = clock.day_fraction() * GameClock.HOURS_PER_DAY
	var intensity: float = intensity_at(hour)
	visible = intensity > 0.0
	light_energy = DAY_ENERGY * sqrt(intensity)
	light_color = DAWN_COLOR.lerp(NOON_COLOR, clampf(intensity * 1.6, 0.0, 1.0))
