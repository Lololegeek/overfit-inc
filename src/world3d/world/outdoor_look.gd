class_name OutdoorLook
extends RefCounted
## Ambiance dehors : remplace le fond noir de l'intérieur par un ciel qui suit
## l'heure (ciel physique le jour, dégradé étoilé la nuit), ajoute un soleil
## pour la rue, une lumière d'ambiance tirée du ciel et une perspective
## atmosphérique légère. Rend l'ambiance d'intérieur quand on rentre.
## Le ciel n'est recalculé qu'à chaque quart d'heure de jeu : le refaire à
## chaque image coûterait cher sur téléphone.

const DAY_TOP: Color = Color(0.22, 0.45, 0.88)
const DAY_HORIZON: Color = Color(0.7, 0.82, 0.95)
const DUSK_HORIZON: Color = Color(1.0, 0.55, 0.35)
const NIGHT_TOP: Color = Color(0.01, 0.015, 0.05)
const NIGHT_HORIZON: Color = Color(0.06, 0.07, 0.16)
const GROUND: Color = Color(0.18, 0.2, 0.17)
const DAY_AMBIENT: Color = Color(0.75, 0.8, 0.9)
const NIGHT_AMBIENT: Color = Color(0.36, 0.42, 0.66)
const NIGHT_AMBIENT_ENERGY: float = 0.75
const SUN_ENERGY: float = 2.1
## La nuit, le même astre fait la lune : on doit voir où l'on marche.
const MOON_COLOR: Color = Color(0.56, 0.68, 1.0)
const MOON_ENERGY: float = 0.42
const MOON_ANGLE: Vector3 = Vector3(-48.0, -28.0, 0.0)
const FOG_DENSITY: float = 0.0022
const FOG_AERIAL: float = 0.55
const SUN_SHADOW_DISTANCE: float = 80.0
const STEPS_PER_HOUR: int = 4

var sun: DirectionalLight3D
var outdoors: bool = false
var _environment: Environment
var _sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
var _day_sky: PhysicalSkyMaterial = PhysicalSkyMaterial.new()
var _sky: Sky = Sky.new()
## Ciel en photo (null si ses panoramas manquent : le ciel calculé reste).
var _photo: PhotoSky = null
var _indoor_background: Environment.BGMode = Environment.BG_COLOR
var _indoor_ambient: Color = Color.WHITE
var _indoor_ambient_energy: float = 0.35
var _indoor_fog: bool = false
var _indoor_ambient_source: Environment.AmbientSource = Environment.AMBIENT_SOURCE_COLOR
var _last_step: int = -1
var _hour: float = 12.0


static func create(environment: Environment) -> OutdoorLook:
	var look: OutdoorLook = OutdoorLook.new()
	look._environment = environment
	look._sky.sky_material = look._sky_material
	look._sky.radiance_size = Sky.RADIANCE_SIZE_128
	look._sky_material.ground_bottom_color = GROUND
	look._sky_material.ground_horizon_color = GROUND.lightened(0.2)
	look.sun = DirectionalLight3D.new()
	look.sun.name = "StreetSun"
	look.sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	look.sun.shadow_enabled = true
	look.sun.directional_shadow_max_distance = SUN_SHADOW_DISTANCE
	look.sun.directional_shadow_blend_splits = true
	look.sun.shadow_blur = 1.5
	look._day_sky.turbidity = 6.0
	look._day_sky.mie_coefficient = 0.004
	look._day_sky.mie_eccentricity = 0.78
	look._day_sky.ground_color = GROUND
	look._day_sky.energy_multiplier = 1.0
	look._day_sky.sun_disk_scale = 1.2
	look._day_sky.use_debanding = true
	look.sun.visible = false
	look._photo = PhotoSky.create(GROUND)
	return look


func set_outdoor(value: bool) -> void:
	if value == outdoors or _environment == null:
		return
	outdoors = value
	if value:
		_indoor_background = _environment.background_mode
		_indoor_ambient = _environment.ambient_light_color
		_indoor_ambient_energy = _environment.ambient_light_energy
		_indoor_fog = _environment.fog_enabled
		_indoor_ambient_source = _environment.ambient_light_source
		_environment.background_mode = Environment.BG_SKY
		_environment.sky = _sky
		_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_environment.fog_enabled = true
		_environment.fog_density = FOG_DENSITY
		_environment.fog_aerial_perspective = FOG_AERIAL
		_environment.fog_sky_affect = 0.25
		_last_step = -1
		_refresh(_hour)
	else:
		_environment.background_mode = _indoor_background
		_environment.ambient_light_color = _indoor_ambient
		_environment.ambient_light_energy = _indoor_ambient_energy
		_environment.ambient_light_source = _indoor_ambient_source
		_environment.fog_enabled = _indoor_fog
	sun.visible = value


func apply_clock(clock: GameClock) -> void:
	_hour = clock.day_fraction() * GameClock.HOURS_PER_DAY
	if outdoors:
		_refresh(_hour)


## Lumière du jour (0 la nuit, 1 à midi) pour une heure décimale.
static func daylight(hour: float) -> float:
	return DaylightCycle.intensity_at(hour)


func _refresh(hour: float) -> void:
	var step: int = floori(hour * STEPS_PER_HOUR)
	if step == _last_step:
		return
	_last_step = step
	var light: float = daylight(hour)
	var day: float = clampf(light * 1.8, 0.0, 1.0)
	var dusk: float = clampf(1.0 - absf(light - 0.25) * 4.0, 0.0, 1.0) if light > 0.0 else 0.0
	var horizon: Color = NIGHT_HORIZON.lerp(DAY_HORIZON, day).lerp(DUSK_HORIZON, dusk * 0.6)
	_sky_material.sky_top_color = NIGHT_TOP.lerp(DAY_TOP, day)
	_sky_material.sky_horizon_color = horizon
	_sky_material.ground_horizon_color = horizon.darkened(0.4)
	# Le ciel en photo s'il est là ; sinon, le jour, ciel physique éclairé par
	# le soleil et, la nuit, le dégradé sombre.
	NightGlass.set_night(1.0 - day)
	if _photo != null:
		_photo.apply(light)
		_sky.sky_material = _photo.material
	else:
		_sky.sky_material = _day_sky if light > 0.0 else _sky_material
	_environment.ambient_light_color = NIGHT_AMBIENT.lerp(DAY_AMBIENT, day)
	_environment.ambient_light_sky_contribution = lerpf(0.0, 1.0, day)
	_environment.ambient_light_energy = lerpf(NIGHT_AMBIENT_ENERGY, 1.0, day)
	_environment.fog_light_color = horizon
	sun.visible = outdoors
	if light <= 0.0:
		sun.light_energy = MOON_ENERGY
		sun.light_color = MOON_COLOR
		sun.rotation_degrees = MOON_ANGLE
		return
	sun.light_energy = SUN_ENERGY * sqrt(light)
	sun.light_color = DaylightCycle.DAWN_COLOR.lerp(DaylightCycle.NOON_COLOR, day)
	# Le soleil tourne avec l'heure : lever à l'est, coucher à l'ouest.
	var span: float = DaylightCycle.SUNSET_HOUR - DaylightCycle.SUNRISE_HOUR
	var arc: float = clampf((hour - DaylightCycle.SUNRISE_HOUR) / span, 0.0, 1.0)
	sun.rotation_degrees = Vector3(-15.0 - 55.0 * sin(arc * PI), 90.0 - 180.0 * arc, 0.0)
