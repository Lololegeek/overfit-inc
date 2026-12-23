class_name PioupiouPage
extends OsAppPage
## Page Pioupiou : le réseau social où les labos, le support d'Alibubba et vos
## clients commentent chaque soir votre journée. Une fois par jour, vous
## pouvez publier vous-même : de la hype, avec un risque de bad buzz.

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
	add_child(OsStyle.app_hero(OsApps.PIOUPIOU, "Le réseau où tout le monde a un avis sur l'IA, surtout les gens qui n'en font pas.", tiles))
	if company.megaprojects.owns(Feed.OWNER_PROJECT):
		add_child(OsStyle.label("Vous possédez Pioupiou. Le bouton « modifier l'algorithme » ne fait rien, mais il fait du bien.",
				OsStyle.SIZE_SMALL, COLOR, true))
	add_child(_publish_card(company))
	if company.feed.posts.is_empty():
		add_child(OsStyle.label("Rien pour l'instant. Les premiers posts arrivent ce soir, comme les premières critiques.",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		return
	for i: int in mini(SHOWN, company.feed.posts.size()):
		add_child(_post_card(company.feed.posts[i], i))


func _publish_card(company: Company) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Publish"
	var line: HBoxContainer = OsStyle.row(14)
	card.add_child(line)
	var me: OsAvatar = OsAvatar.create("Overfit Inc.", 54, OsStyle.ACCENT)
	me.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(me)
	var rows: VBoxContainer = OsStyle.column(8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var heading: Label = OsStyle.label("Quoi de neuf, Overfit Inc. ?", OsStyle.SIZE_TITLE, OsStyle.TEXT)
	heading.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(heading)
	var day: int = _session.time.clock.day()
	var posted: bool = company.feed.last_player_day == day
	rows.add_child(OsStyle.label("C'est fait pour aujourd'hui. Les commentaires arrivent, comme toujours." if posted
			else "Un post par jour. Plus c'est gros, plus ça buzze, et plus ça peut mal tourner.",
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var buttons: HFlowContainer = HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 6)
	buttons.add_theme_constant_override("v_separation", 6)
	rows.add_child(buttons)
	for post: FeedPlayerPost in _session.data.feed.player_posts:
		var blocker: String = company.feed.post_blocker(post, day)
		var button: Button = OsStyle.button(post.label, blocker.is_empty(), COLOR)
		button.name = "Publish_%s" % post.id
		button.disabled = not blocker.is_empty()
		button.tooltip_text = blocker if not blocker.is_empty() else describe(post)
		button.pressed.connect(func() -> void:
			var backfires: int = _session.company.feed.backfires
			var error: String = _session.post_on_feed(post.id)
			if not error.is_empty():
				message.emit(error, true)
			else:
				message.emit(publish_outcome(_session.company.feed, _session.data.feed, backfires), false))
		buttons.add_child(button)
	return card


## Phrase affichée après une publication : bad buzz si quelqu'un a répondu.
static func publish_outcome(feed: Feed, settings: FeedSettings, backfires_before: int) -> String:
	if feed.backfires <= backfires_before or feed.posts.is_empty():
		return "Publié. Croisez les doigts."
	var account: FeedAccount = settings.find_account(feed.posts[0].account_id)
	var who: String = account.name if account != null else "Quelqu'un"
	return "Bad buzz ! %s vous a répondu. Ça part en vrille." % who


## Effet d'un post en clair, pour l'infobulle du bouton.
static func describe(post: FeedPlayerPost) -> String:
	var parts: PackedStringArray = []
	if post.hype != 0.0:
		parts.append("hype %+.0f" % post.hype)
	if post.reputation != 0.0:
		parts.append("réputation %+.1f" % post.reputation)
	parts.append("risque de bad buzz %d %%" % roundi(post.backfire_chance * 100.0))
	return ", ".join(parts)


func _post_card(post: FeedPost, index: int) -> PanelContainer:
	var account: FeedAccount = _session.data.feed.find_account(post.account_id)
	var color: Color = account.color if account != null else OsStyle.TEXT_MUTED
	var card: PanelContainer = PanelContainer.new()
	card.name = "Post_%d" % index
	var box: StyleBoxFlat = OsStyle.panel(Color(COLOR, 0.07) if post.about_you else Color(0.08, 0.075, 0.14, 0.9),
			Color(COLOR, 0.45) if post.about_you else Color(1, 1, 1, 0.08), 16)
	box.set_corner_radius_all(16)
	card.add_theme_stylebox_override("panel", box)
	var line: HBoxContainer = OsStyle.row(12)
	card.add_child(line)
	var avatar: OsAvatar = OsAvatar.create(account.name if account != null else String(post.account_id), 50, color)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(avatar)
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var header: HBoxContainer = OsStyle.row(8)
	var author: Label = OsStyle.label(account.name if account != null else String(post.account_id), OsStyle.SIZE_BODY, OsStyle.TEXT)
	author.add_theme_font_override("font", UiKit.FONT_BOLD)
	header.add_child(author)
	header.add_child(OsStyle.label(account.handle if account != null else "", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	if post.about_you:
		header.add_child(UiKit.pill("parle de vous", COLOR, OsStyle.SIZE_TINY))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("· jour %d" % (post.day + 1), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	rows.add_child(header)
	rows.add_child(OsStyle.label(post.text, OsStyle.SIZE_BODY + 1, OsStyle.TEXT, true))
	var actions: HBoxContainer = OsStyle.row(22)
	actions.add_child(OsStyle.label("♥ %d j'aime" % post.likes, OsStyle.SIZE_SMALL, Color(0.98, 0.45, 0.6)))
	actions.add_child(OsStyle.label("↻ %d" % (post.likes / 7), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	actions.add_child(OsStyle.label("↩ %d" % (post.likes / 11), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	rows.add_child(actions)
	return card
