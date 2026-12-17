class_name PioupiouPage
extends OsAppPage
## Page Pioupiou : le réseau social où les labos, le support d'Alibubba et vos
## clients commentent chaque soir votre journée. Lecture seule.

const COLOR: Color = Color(0.45, 0.8, 1.0)
const SHOWN: int = 25


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var about_you: int = 0
	for post: FeedPost in company.feed.posts:
		if post.about_you:
			about_you += 1
	var tiles: Array[Control] = [
		OsStyle.stat_tile("posts sur vous", str(about_you), COLOR),
		OsStyle.stat_tile("hype", "%.0f" % company.funding.hype, OsStyle.WARNING),
	]
	add_child(OsStyle.hero("Pioupiou", "Le réseau où tout le monde a un avis sur l'IA, surtout les gens qui n'en font pas.", COLOR, tiles))
	if company.megaprojects.owns(Feed.OWNER_PROJECT):
		add_child(OsStyle.label("Vous possédez Pioupiou. Le bouton « modifier l'algorithme » ne fait rien, mais il fait du bien.",
				OsStyle.SIZE_SMALL, COLOR, true))
	if company.feed.posts.is_empty():
		add_child(OsStyle.label("Rien pour l'instant. Les premiers posts arrivent ce soir, comme les premières critiques.",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		return
	for i: int in mini(SHOWN, company.feed.posts.size()):
		add_child(_post_card(company.feed.posts[i], i))


func _post_card(post: FeedPost, index: int) -> PanelContainer:
	var account: FeedAccount = _session.data.feed.find_account(post.account_id)
	var color: Color = account.color if account != null else OsStyle.TEXT_MUTED
	var card: PanelContainer = OsStyle.accent_card(COLOR) if post.about_you else OsStyle.card()
	card.name = "Post_%d" % index
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(account.name if account != null else String(post.account_id), OsStyle.SIZE_BODY, color))
	header.add_child(OsStyle.label(account.handle if account != null else "", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("Jour %d" % (post.day + 1), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	rows.add_child(header)
	rows.add_child(OsStyle.label(post.text, OsStyle.SIZE_BODY, OsStyle.TEXT, true))
	rows.add_child(OsStyle.label("%d j'aime" % post.likes, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	return card
