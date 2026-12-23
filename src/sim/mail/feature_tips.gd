class_name FeatureTips
extends RefCounted
## Mails « astuce » envoyés une fois pour faire découvrir les applis du PC que
## le joueur n'a pas encore ouvertes : AgentOps et Persona dès le palier
## Startup, RoboFab et Bidule dès le palier Scale-up. Un mail n'est pas
## envoyé si le joueur se sert déjà des deux applis qu'il présente.

const SENDER: String = "Kévin (GPU d'occasion)"
const ADDRESS: String = "kevin@gpu-occasion.biz"

## [identifiant, palier minimum, objet, texte].
const TIPS: Array[Array] = [
	[&"agents_assistants", 1, "Deux applis que vous n'avez pas ouvertes (astuce de Kévin)",
		"Salut l'ami·e,\n\nJ'ai vu ta camionnette de serveurs passer, ça pousse dans le garage. Deux trucs que tout le monde rate sur le PC :\n\n• AgentOps : tu poses des agents IA sur une machine et ils bossent pour toi (recrutement, compta, support…). Plus tu les laisses en autonomie, plus ils rapportent. Et plus ils font de bêtises. Ne leur donne pas la carte bancaire le premier jour.\n\n• Persona : tu vends ton propre assistant IA au grand public, avec un caractère, des talents et un prix par mois. Les abonnés arrivent si ton modèle est bon et si la machine tient la charge.\n\nLes deux prennent de la place sur tes machines, comme les contrats. Garde un peu de marge.\n\nKévin\nP.-S. La RX 6600, tu me la rends quand tu veux. Pas de pression."],
	[&"robots_gadgets", 2, "Des robots et des breloques (encore une astuce de Kévin)",
		"Re-salut,\n\nMaintenant que t'es une vraie boîte, deux applis à essayer :\n\n• RoboFab : tu conçois un robot (aspirateur, drone, chien…), tu choisis un métier et un cerveau parmi tes modèles, puis tu le fabriques en série. Ils bossent chaque soir et rapportent un peu. Ils s'évadent aussi, parfois. Ils reviennent rarement.\n\n• Bidule : tu dessines un gadget IA (breloque, broche, lunettes…), l'usine te fait un prototype, puis des lots. Ceux qui l'achètent s'abonnent à ton assistant de Persona.\n\nTes robots viendront même faire leur ronde dans le garage. Le mien a aspiré une chaussette. Il en est fier.\n\nKévin"],
]


## Envoie les astuces dues ce soir (une au plus par soir).
static func end_day(company: Company, day: int) -> MailMessage:
	if company.sandbox:
		return null
	for tip: Array in TIPS:
		var id: String = String(tip[0])
		if company.stats.tips_sent.has(id) or company.tier.index < int(tip[1]):
			continue
		company.stats.tips_sent.append(id)
		if _already_used(company, tip[0]):
			continue
		var message: MailMessage = MailMessage.new(SENDER, ADDRESS, tip[2], tip[3], day)
		company.mailbox.add(message)
		return message
	return null


static func _already_used(company: Company, id: StringName) -> bool:
	match id:
		&"agents_assistants":
			return company.agents.next_id() > 1 and company.store.next_assistant_id > 1
		&"robots_gadgets":
			return company.robots.next_id() > 1 and company.store.next_gadget_id > 1
	return false
