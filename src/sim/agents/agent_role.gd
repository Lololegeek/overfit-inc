class_name AgentRole
extends RefCounted
## Rôle d'un agent IA (data/agents.json) : ce qu'il fait pour l'entreprise.
## « revenue » rapporte de l'argent chaque jour (loué à des clients) ; les
## autres effets nourrissent les multiplicateurs de la boîte (offres, paie,
## électricité, vitesse du labo) ou la hype.

const REVENUE: StringName = &"revenue"
const HYPE: StringName = &"hype"
## Effets qui deviennent des multiplicateurs, comme ceux des mégaprojets.
const FACTORS: Array[StringName] = [&"offers", &"pay", &"electricity", &"lab_speed"]

var id: StringName
var name: String
var description: String
var effect: StringName
## Euros par jour (revenue), hype par jour (hype), ou variation du multiplicateur.
var value: float
var min_quality: float
var lines: PackedStringArray
var incidents: Array[AgentIncident] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AgentRole:
	var role: AgentRole = AgentRole.new()
	role.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, role.id]
	role.name = reader.read_string(data, "name", own)
	role.description = reader.read_string(data, "description", own)
	role.effect = StringName(reader.read_string(data, "effect", own))
	if role.effect != REVENUE and role.effect != HYPE and not FACTORS.has(role.effect):
		reader.add_error(own, "effet de rôle inconnu « %s »" % role.effect)
	role.value = reader.read_float(data, "value", own)
	role.min_quality = reader.read_float(data, "min_quality", own, 0.0, 100.0)
	role.lines = reader.read_string_list(data, "lines", own)
	role.incidents = AgentIncident.list_from(data, own, reader)
	return role


## Part du travail bien faite selon la qualité du modèle (0,05 à 0,97).
func success(quality: float) -> float:
	return clampf(0.6 + (quality - min_quality) / 35.0, 0.05, 0.97)
