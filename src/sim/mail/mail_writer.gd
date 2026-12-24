class_name MailWriter
extends RefCounted
## Rédige les mails : offres des clients dans leur style, mails du support des
## hébergeurs après une panne, et courriers de la vie de l'entreprise.

const ACCENTS: Dictionary[String, String] = {
	"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a", "ç": "c", "ô": "o", "î": "i", "ï": "i", "ù": "u", "û": "u",
}


static func offer_mail(contract: Contract, template: MailTemplate, bench_name: String, day: int, rng: RngService) -> MailMessage:
	var concurrent: int = contract.workload.concurrent_requests
	var parts: PackedStringArray = [
		Provider.pick_line(template.greetings, rng),
		Provider.pick_line(template.intros, rng).replace("{request}", contract.request_text),
		"Mes conditions :\n- %d utilisateur%s en même temps, prompts d'environ %d tokens\n- au moins %.0f tokens/s par réponse, réponse complète en moins de %.0f s\n- un score d'au moins %.0f sur %s\n- %s par jour pendant %d jours (pénalité de %s par jour raté)" % [
			concurrent, "s" if concurrent > 1 else "", contract.workload.prompt_tokens, contract.min_stream_tps,
			contract.max_response_s, contract.min_score, bench_name, Money.format(contract.daily_pay_cents),
			contract.duration_days, Money.format(contract.penalty_cents)],
		"L'offre tient jusqu'au jour %d." % (contract.offer_expires_day + 1),
		"%s\n%s" % [Provider.pick_line(template.closings, rng), contract.client_name],
		Provider.pick_line(template.ps_lines, rng),
	]
	var message: MailMessage = MailMessage.new(contract.client_name, "%s@%s" % [_slug(contract.client_name), template.from_domain],
			Provider.pick_line(template.subjects, rng), "\n\n".join(parts), day)
	message.contract_id = contract.id
	return message


static func outage_mail(provider: Provider, deployment: Deployment, day: int, rng: RngService) -> MailMessage:
	var body: String = "Bonjour cher client,\n\nConcernant %s : %s\n\n%s\n\nL'équipe %s" % [
		deployment.name, deployment.down_reason, Provider.pick_line(provider.support_lines, rng), provider.name]
	return MailMessage.new("Support %s" % provider.name, "support@%s.cloud" % _slug(provider.name.get_slice(" ", 0)),
			Provider.pick_line(provider.support_mail_subjects, rng), body, day)


static func tier_mail(tier: TierDef, day: int) -> MailMessage:
	var body: String = "Bonjour,\n\nJ'ai fait les comptes : votre entreprise passe au palier « %s ».\n\n%s\n\n%s\n\nVotre expert-comptable (qui n'a toujours pas reçu ses honoraires)" % [
		tier.name, tier.unlock_text, tier.flavor_text]
	return MailMessage.new("Votre expert-comptable", "compta@cabinet-chiffres.fr", "Félicitations : palier %s" % tier.name, body, day)


## Mail de l'investisseur après une levée réussie.
static func funding_mail(investor: Investor, settings: FundingSettings, funding: Funding, outcome: PitchOutcome, day: int) -> MailMessage:
	var round_def: FundingRound = settings.rounds[clampi(funding.round_index - 1, 0, settings.rounds.size() - 1)]
	var stake: String = "Il vous reste %.1f %% du capital." % (funding.ownership * 100.0)
	if funding.is_public:
		stake += " Action %s cotée sur le %s à %s." % [settings.ticker, settings.exchange, Money.format(roundi(funding.share_price))]
	var body: String = "Bonjour,\n\n%s\n\nLe virement de %s est parti. %s\n\nPetit rappel : cet argent sert à grandir, pas à acheter un baby-foot. (Un seul baby-foot, à la rigueur.)\n\n%s" % [
		outcome.text, Money.format(outcome.raised_cents), stake, investor.name]
	return MailMessage.new(investor.name, "deals@%s.vc" % String(investor.id).replace("_", "-"),
			"%s bouclée : %s levés" % [round_def.name, Money.format(outcome.raised_cents)], body, day)


static func season_mail(lines: Array[String], day: int) -> MailMessage:
	var body: String = "Bonjour,\n\nVoici le palmarès officiel de la saison :\n\n%s\n\nLe Comité des Classements (aucun lien avec Bench Maxxers SAS)" % "\n".join(lines)
	return MailMessage.new("Comité des Classements", "palmares@classements-ia.org", "Palmarès de la saison", body, day)


## Mail qui annonce un objectif atteint, sa récompense et le suivant.
static func goal_mail(goal: GoalDef, next_goal: GoalDef, day: int) -> MailMessage:
	var body: String = "%s\n\n---\nObjectif atteint : %s\nRécompense : %s" % [goal.mail_text, goal.title, goal.reward_text()]
	if next_goal != null:
		body += "\nObjectif suivant : %s. %s" % [next_goal.title, next_goal.description]
	elif goal.victory:
		body += "\nVous avez fini le jeu. Le garage continue de tourner : vous pouvez jouer en mode libre aussi longtemps que vous voulez."
	return MailMessage.new(goal.from_name, goal.from_address, "Objectif atteint : %s" % goal.title, body, day)


## Revue de presse hebdomadaire : les dernières nouvelles du marché.
static func gazette_mail(news: Array[String], day: int, count: int = 6) -> MailMessage:
	var lines: PackedStringArray = []
	for i: int in mini(count, news.size()):
		lines.append("- %s" % news[i])
	@warning_ignore("integer_division")
	var week: int = (day + 1) / 7
	var body: String = "Chère lectrice, cher lecteur,\n\nVoici l'essentiel de la semaine dans l'IA :\n\n%s\n\nÀ la semaine prochaine. Cette gazette a été rédigée par un humain (c'est ce que dit le modèle qui l'a écrite).\n\nLa Gazette de l'IA" % "\n".join(lines)
	return MailMessage.new("La Gazette de l'IA", "newsletter@gazette-ia.news", "La semaine dans l'IA (semaine %d)" % week, body, day)


## Rapport du labo à la sortie d'un modèle maison.
static func lab_mail(model: ModelSpec, score_lines: Array[String], verdict: String, day: int) -> MailMessage:
	var body: String = "Bonjour patron,\n\nL'entraînement est terminé : %s est disponible dans GPU Manager, et les juges l'ont déjà évalué.\n\n%s\n\n%s" % [
		model.name, "\n".join(score_lines), model.flavor_text]
	if not verdict.is_empty():
		body += "\n\n%s" % verdict
	body += "\n\nVotre équipe du labo (vous, avec une blouse)"
	return MailMessage.new("Labo Overfit", "labo@overfit.inc", "Sortie de %s" % model.name, body, day)


static func welcome_mail() -> MailMessage:
	var body: String = "Bienvenue dans votre messagerie !\n\nLes clients vous écriront ici pour proposer des contrats. Vous pouvez les signer directement depuis leur mail, ou depuis ClientHub.\n\nVotre but : passer du garage au numéro 1 mondial de l'IA. L'application Objectifs vous dit quoi faire ensuite, étape par étape, et les autres applis arrivent sur le bureau au fil de vos progrès.\n\nPour commencer : lancez un modèle sur le PC du garage dans GPU Manager, signez une offre qu'il peut tenir (regardez la prévision de SLA dans ClientHub), puis allez dormir pour passer au jour suivant.\n\nConseil : lisez les post-scriptum. C'est là que les clients disent la vérité.\n\nL'équipe Overfit OS"
	var message: MailMessage = MailMessage.new("Overfit OS", "bienvenue@overfit.os", "Bienvenue dans votre boîte mail", body, 0)
	return message


## « Léa (thèse en 7e année) » → « lea.these.en.7e.annee ».
static func _slug(text: String) -> String:
	var simplified: String = text.to_lower()
	for accent: String in ACCENTS:
		simplified = simplified.replace(accent, ACCENTS[accent])
	var result: String = ""
	var last_dot: bool = true
	for i: int in simplified.length():
		var c: String = simplified[i]
		var ok: bool = (c >= "a" and c <= "z") or (c >= "0" and c <= "9")
		if ok:
			result += c
			last_dot = false
		elif not last_dot:
			result += "."
			last_dot = true
	result = result.trim_suffix(".")
	return result if not result.is_empty() else "contact"
