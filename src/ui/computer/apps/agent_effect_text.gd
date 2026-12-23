class_name AgentEffectText
extends RefCounted
## Ce qu'un rôle d'agent apporte, en clair, pour un rendement donné.


static func describe(role: AgentRole, output: float, cash_scale: float) -> String:
	match role.effect:
		AgentRole.REVENUE:
			return "%s par jour" % Money.format(roundi(role.value * output * cash_scale * Provider.CENTS_PER_EURO))
		AgentRole.HYPE:
			return "+%.1f de hype par jour" % (role.value * output)
		&"offers":
			return "%+.0f %% d'offres" % (role.value * output * 100.0)
		&"pay":
			return "%+.0f %% sur la paie des contrats" % (role.value * output * 100.0)
		&"electricity":
			return "%+.0f %% d'électricité" % (role.value * output * 100.0)
		&"lab_speed":
			return "%+.0f %% de vitesse au labo" % (role.value * output * 100.0)
	return ""
