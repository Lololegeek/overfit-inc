class_name EffectPills
extends RefCounted
## Effets d'un aménagement ou d'une agence en pastilles : vertes quand ça
## arrange le joueur, rouges quand ça le gêne. On lit le compromis d'un coup d'œil.

const NAMES: Dictionary[StringName, String] = {
	&"pay": "paie des contrats",
	&"offers": "offres",
	&"electricity": "électricité",
	&"outage": "pannes",
	&"lab_speed": "vitesse du labo",
	&"robot_pay": "paie des robots",
	&"robot_market": "places pour les robots",
	&"robot_price": "prix des robots",
	&"robot_incidents": "bêtises de robots",
	&"market": "places pour les robots",
	&"incidents": "bêtises",
}
## Multiplicateurs qu'on préfère voir baisser.
const LOWER_IS_BETTER: Array[StringName] = [&"electricity", &"outage", &"robot_price", &"robot_incidents", &"incidents"]


## [texte, bonne nouvelle ?] pour chaque effet, les avantages d'abord.
static func parts(effects: Dictionary[StringName, float], agency: bool = false) -> Array[Array]:
	var good: Array[Array] = []
	var bad: Array[Array] = []
	for effect: StringName in effects:
		var value: float = effects[effect]
		var entry: Array = _entry(effect, value, agency)
		if bool(entry[1]):
			good.append(entry)
		else:
			bad.append(entry)
	return good + bad


static func flow(effects: Dictionary[StringName, float], agency: bool = false) -> HFlowContainer:
	var box: HFlowContainer = HFlowContainer.new()
	box.name = "Effects"
	box.add_theme_constant_override("h_separation", 6)
	box.add_theme_constant_override("v_separation", 6)
	for entry: Array in parts(effects, agency):
		box.add_child(UiKit.pill(entry[0], OsStyle.SUCCESS if entry[1] else OsStyle.DANGER, OsStyle.SIZE_SMALL))
	return box


static func _entry(effect: StringName, value: float, agency: bool) -> Array:
	match effect:
		&"cash_eur":
			return ["%s / jour" % Money.format_signed(roundi(value * Provider.CENTS_PER_EURO)), value > 0.0]
		&"hype":
			return ["hype %+.1f / jour" % value, value > 0.0]
		&"reputation":
			return ["réputation %+.2f / jour" % value, value > 0.0]
		&"quality":
			return ["clients exigeants : %+.0f de qualité" % value, value < 0.0]
		&"upkeep":
			return ["entretien %+.0f points" % (value * 100.0), value < 0.0]
	var caption: String = "paie des robots" if agency and effect == &"pay" else String(NAMES.get(effect, String(effect)))
	var better: bool = value < 1.0 if LOWER_IS_BETTER.has(effect) else value > 1.0
	return ["%s %+.0f %%" % [caption, (value - 1.0) * 100.0], better]
