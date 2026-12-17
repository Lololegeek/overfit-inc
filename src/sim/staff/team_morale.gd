class_name TeamMorale
extends RefCounted
## Moral de l'équipe, de 0 à 100 : il change le rendement de tout le monde,
## baisse avec les pannes et les licenciements, remonte avec une fête (payante).
## En dessous d'un seuil, quelqu'un finit par démissionner.

const MIN_VALUE: float = 0.0
const MAX_VALUE: float = 100.0

var value: float = 70.0
## Jour de la dernière fête d'équipe (-1 : jamais).
var last_party_day: int = -1
## Vrai une fois l'alerte « moral bas » donnée, jusqu'à ce qu'il remonte.
var low_warned: bool = false


static func create(settings: MoraleSettings) -> TeamMorale:
	var morale: TeamMorale = TeamMorale.new()
	morale.value = settings.start
	return morale


func change(amount: float) -> void:
	value = clampf(value + amount, MIN_VALUE, MAX_VALUE)


## Multiplicateur appliqué aux effets des métiers : 1 au moral « normal »
## (la cible), le minimum à 0 et le maximum à 100.
func productivity(settings: MoraleSettings) -> float:
	var neutral: float = clampf(settings.target, 1.0, MAX_VALUE - 1.0)
	if value <= neutral:
		return lerpf(settings.min_productivity, 1.0, value / neutral)
	return lerpf(1.0, settings.max_productivity, (value - neutral) / (MAX_VALUE - neutral))


func is_low(settings: MoraleSettings) -> bool:
	return value < settings.low_threshold


## Vrai le premier soir où le moral est bas (une alerte par passage sous le seuil).
func take_low_warning(settings: MoraleSettings) -> bool:
	if not is_low(settings):
		low_warned = false
		return false
	if low_warned:
		return false
	low_warned = true
	return true


## Soirée : retour doux vers la cible, puis le stress des pannes du jour.
func end_day(settings: MoraleSettings, outages: int) -> void:
	change((settings.target - value) * settings.drift_per_day)
	change(-settings.outage_penalty * mini(outages, settings.max_outages_counted))


func party_cost_cents(settings: MoraleSettings, team_size: int, cash_scale: float) -> int:
	return roundi(settings.party_cost_per_person_eur * 100.0 * team_size * maxf(1.0, cash_scale))


## Raison pour laquelle on ne peut pas fêter ce jour-là, ou "".
func party_blocker(settings: MoraleSettings, team_size: int, day: int) -> String:
	if team_size == 0:
		return "Une fête tout·e seul·e, c'est juste un mardi soir."
	if last_party_day >= 0 and day - last_party_day < settings.party_cooldown_days:
		return "La dernière fête date d'il y a %d jour%s. Les foies ont besoin d'une semaine." % [
				day - last_party_day, "s" if day - last_party_day > 1 else ""]
	return ""


func throw_party(settings: MoraleSettings, day: int) -> void:
	last_party_day = day
	change(settings.party_gain)


## Libellé lisible du moral.
func mood() -> String:
	if value >= 80.0:
		return "au top"
	if value >= 60.0:
		return "correct"
	if value >= 40.0:
		return "fatigué"
	if value >= 25.0:
		return "tendu"
	return "au bord de la démission"


func to_dict() -> Dictionary:
	return {"value": value, "last_party_day": last_party_day, "low_warned": low_warned}


func load_dict(data: Dictionary) -> void:
	value = clampf(SaveRead.float_of(data, "value", value), MIN_VALUE, MAX_VALUE)
	last_party_day = SaveRead.int_of(data, "last_party_day", -1)
	low_warned = SaveRead.bool_of(data, "low_warned", false)
