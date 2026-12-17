class_name StaffEffects
extends RefCounted
## Somme des effets de l'équipe sur l'entreprise. Chaque employé apporte les
## effets de son métier (multipliés par son rendement) et ceux de son trait.

const OFFERS_BONUS: StringName = &"offers_bonus"
const PAY_BONUS: StringName = &"pay_bonus"
const OUTAGE_REDUCTION: StringName = &"outage_reduction"
const LAB_SPEED: StringName = &"lab_speed"
const HYPE_PER_DAY: StringName = &"hype_per_day"
const REPUTATION_PER_DAY: StringName = &"reputation_per_day"
const KEYS: Array[StringName] = [OFFERS_BONUS, PAY_BONUS, OUTAGE_REDUCTION, LAB_SPEED, HYPE_PER_DAY, REPUTATION_PER_DAY]
## Les pannes ne descendent jamais sous ce facteur (personne n'est parfait).
const MIN_OUTAGE_FACTOR: float = 0.25
const MAX_OUTAGE_FACTOR: float = 2.0

var totals: Dictionary[StringName, float] = {}


## Lit l'objet « effects » d'un métier ou d'un trait, en refusant les clés inconnues.
static func read(data: Dictionary, context: String, reader: DataReader) -> Dictionary[StringName, float]:
	var effects: Dictionary[StringName, float] = reader.read_optional_float_map(data, "effects", context)
	for key: StringName in effects:
		if not KEYS.has(key):
			reader.add_error(context, "effet d'employé inconnu « %s »" % key)
	return effects


## `team_productivity` vient du moral : il multiplie les effets des métiers.
static func of(employees: Array[Employee], settings: StaffSettings, team_productivity: float = 1.0) -> StaffEffects:
	var result: StaffEffects = StaffEffects.new()
	for employee: Employee in employees:
		var role: StaffRole = settings.find_role(employee.role_id)
		var quirk: StaffQuirk = settings.find_quirk(employee.quirk_id)
		var productivity: float = (quirk.productivity if quirk != null else 1.0) * team_productivity
		if role != null:
			for key: StringName in role.effects:
				result.add(key, role.effects[key] * productivity)
		if quirk != null:
			for key: StringName in quirk.effects:
				result.add(key, quirk.effects[key])
	return result


func add(key: StringName, amount: float) -> void:
	totals[key] = float(totals.get(key, 0.0)) + amount


func value(key: StringName) -> float:
	return float(totals.get(key, 0.0))


## Facteur appliqué aux chances de panne (1 = aucun effet).
func outage_factor() -> float:
	return clampf(1.0 - value(OUTAGE_REDUCTION), MIN_OUTAGE_FACTOR, MAX_OUTAGE_FACTOR)


## Résumé lisible pour la page de l'équipe, par exemple « +0,8 offre/jour · -20 % de pannes ».
static func describe(effects: Dictionary[StringName, float], scale: float = 1.0) -> String:
	var parts: PackedStringArray = []
	for key: StringName in KEYS:
		if not effects.has(key) or is_zero_approx(effects[key]):
			continue
		var amount: float = effects[key] * scale
		match key:
			OFFERS_BONUS:
				parts.append("%+.2f offre/jour" % amount)
			PAY_BONUS:
				parts.append("%+.0f %% de paie" % (amount * 100.0))
			OUTAGE_REDUCTION:
				parts.append("%+.0f %% de pannes" % (-amount * 100.0))
			LAB_SPEED:
				parts.append("%+.0f %% de vitesse au labo" % (amount * 100.0))
			HYPE_PER_DAY:
				parts.append("%+.1f hype/jour" % amount)
			REPUTATION_PER_DAY:
				parts.append("%+.2f réputation/jour" % amount)
	return " · ".join(parts) if not parts.is_empty() else "aucun effet mesurable"
