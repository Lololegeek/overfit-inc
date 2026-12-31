class_name Feed
extends RefCounted
## Fil du réseau social Pioupiou : chaque soir, quelques posts des comptes
## parodiques, et des réactions à la journée du joueur (pannes, SLA, palier,
## objectif, mégaprojet). Le plus récent en premier.

const RNG_SALT: int = 0xB1D5
const COMPANY_NAME: String = "Overfit Inc."
## Les posts sur vous font plus de likes si vous possédez Pioupiou.
const OWNER_PROJECT: StringName = &"buy_pioupiou"
## Places du classement de fin de saison qui valent un podium.
const PODIUM_SIZE: int = 3

var rng: RngService
var posts: Array[FeedPost] = []
var _megaprojects_seen: int = 0
## Assistants et gadgets grand public déjà annoncés (prochains numéros vus).
var _assistants_seen: int = 1
var _gadgets_seen: int = 1
## Gammes de robots et agents IA déjà annoncés (prochains numéros vus).
var _robots_seen: int = 1
var _agents_seen: int = 1
## Dernier jour où le joueur a publié, et dernier jour avec une panne.
var last_player_day: int = -1
var last_outage_day: int = -1
## Posts publiés par le joueur, et bad buzz subis.
var published: int = 0
var backfires: int = 0


static func create(seed_value: int) -> Feed:
	var feed: Feed = Feed.new()
	feed.rng = RngService.new(seed_value ^ RNG_SALT)
	return feed


## Premiers posts d'une nouvelle partie, pour que le fil ne soit pas vide au
## jour 1 : deux réactions à l'ouverture de l'entreprise et deux posts du réseau.
func welcome(settings: FeedSettings, company: Company) -> void:
	for i: int in mini(2, settings.filler.size()):
		_publish(settings, company, settings.filler[rng.next_int_range(0, settings.filler.size() - 1)], 0, false)
	var lines: Array[FeedLine] = settings.reaction_lines(&"launch")
	for i: int in mini(2, lines.size()):
		var line: FeedLine = lines.pop_at(rng.next_int_range(0, lines.size() - 1))
		_publish(settings, company, line, 0, true)


## Publie les posts du soir de la journée `day` d'après le rapport du jour.
func end_day(settings: FeedSettings, company: Company, report: DayReport, day: int) -> void:
	if report.outages > 0:
		last_outage_day = day
	var triggers: Array[StringName] = _triggers(company, report, day)
	for trigger: StringName in triggers:
		var lines: Array[FeedLine] = settings.reaction_lines(trigger)
		if not lines.is_empty():
			_publish(settings, company, lines[rng.next_int_range(0, lines.size() - 1)], day, true)
	var releases: Array[FeedLine] = settings.reaction_lines(&"rival_release")
	if report.releases > 0 and not releases.is_empty():
		_publish(settings, company, releases[rng.next_int_range(0, releases.size() - 1)], day, false)
	var count: int = rng.next_int_range(settings.posts_per_day_min, settings.posts_per_day_max)
	for i: int in count:
		if settings.filler.is_empty():
			break
		_publish(settings, company, settings.filler[rng.next_int_range(0, settings.filler.size() - 1)], day, false)
	while posts.size() > settings.max_kept:
		posts.pop_back()


## Raison pour laquelle le joueur ne peut pas publier ce post le jour `day`,
## ou "" s'il le peut.
func post_blocker(post: FeedPlayerPost, day: int) -> String:
	if last_player_day == day:
		return "Un post par jour : vous avez déjà publié aujourd'hui."
	if post.after_outage and (last_outage_day < 0 or last_outage_day < day - 1):
		return "Il faut d'abord une panne pour s'excuser."
	return ""


## Publie un post du joueur ; peut déclencher un bad buzz. Renvoie une erreur
## lisible, ou "" si c'est publié.
func post_as_player(settings: FeedSettings, company: Company, id: StringName, day: int) -> String:
	var post: FeedPlayerPost = settings.find_player_post(id)
	if post == null:
		return "Post inconnu."
	var blocker: String = post_blocker(post, day)
	if not blocker.is_empty():
		return blocker
	last_player_day = day
	published += 1
	var line: FeedLine = FeedLine.new()
	line.account_id = FeedSettings.PLAYER_ACCOUNT
	line.text = post.text
	_publish(settings, company, line, day, true)
	company.funding.add_hype(post.hype)
	company.reputation.change(post.reputation)
	if rng.chance(post.backfire_chance):
		backfires += 1
		_publish(settings, company, post.backfire, day, true)
		company.funding.add_hype(post.backfire_hype)
		company.reputation.change(post.backfire_reputation)
	return ""


func _triggers(company: Company, report: DayReport, day: int) -> Array[StringName]:
	var result: Array[StringName] = []
	if report.outages > 0:
		result.append(&"outage")
	if report.contracts_failed > 0:
		result.append(&"sla_fail")
	elif report.contracts_met >= 2 and rng.chance(0.35):
		result.append(&"sla_good")
	if report.tier_reached >= 0:
		result.append(&"tier")
	if not report.goals_completed.is_empty():
		result.append(&"goal")
	if report.season_rank >= 1:
		result.append(&"podium" if report.season_rank <= PODIUM_SIZE else &"season_flop")
	if company.staff.morale.last_party_day == day:
		result.append(&"party")
	if report.tower_opened != null:
		result.append(&"tower")
	if report.staff_quits > 0:
		result.append(&"team_quit")
	if company.saga.last_day == day:
		result.append(&"saga")
	if company.acquisitions.last_offer_day == day:
		result.append(&"buyout")
	if company.acquisitions.last_refuse_day == day:
		result.append(&"buyout_refused")
	if company.challenges.last_win_day == day:
		result.append(&"challenge")
	var owned: int = company.megaprojects.owned.size()
	if owned > _megaprojects_seen:
		result.append(&"megaproject")
	_megaprojects_seen = owned
	if company.store.next_assistant_id > _assistants_seen:
		result.append(&"assistant_launch")
	_assistants_seen = company.store.next_assistant_id
	if company.store.next_gadget_id > _gadgets_seen:
		result.append(&"gadget_launch")
	_gadgets_seen = company.store.next_gadget_id
	if _robots_seen < 0:
		_robots_seen = company.robots.next_id()
	if _agents_seen < 0:
		_agents_seen = company.agents.next_id()
	if company.robots.next_id() > _robots_seen:
		result.append(&"robot_launch")
	_robots_seen = company.robots.next_id()
	if company.agents.next_id() > _agents_seen:
		result.append(&"agent_launch")
	_agents_seen = company.agents.next_id()
	return result


func _publish(settings: FeedSettings, company: Company, line: FeedLine, day: int, about_you: bool) -> void:
	var post: FeedPost = FeedPost.new()
	post.account_id = line.account_id
	post.text = line.text.replace("{company}", COMPANY_NAME)
	post.day = day
	post.about_you = about_you
	var reach: float = 1.0 + company.funding.hype / 25.0
	if about_you and company.megaprojects.owns(OWNER_PROJECT):
		reach *= 3.0
	post.likes = roundi(rng.next_int_range(3, 400) * reach)
	posts.push_front(post)


func to_dict() -> Dictionary:
	var raw: Array[Dictionary] = []
	for post: FeedPost in posts:
		raw.append(post.to_dict())
	return {"rng": rng.to_dict(), "posts": raw, "megaprojects_seen": _megaprojects_seen,
			"assistants_seen": _assistants_seen, "gadgets_seen": _gadgets_seen,
			"robots_seen": _robots_seen, "agents_seen": _agents_seen,
			"last_player_day": last_player_day, "last_outage_day": last_outage_day,
			"published": published, "backfires": backfires}


func load_dict(data: Dictionary) -> void:
	rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	_megaprojects_seen = SaveRead.int_of(data, "megaprojects_seen")
	_assistants_seen = SaveRead.int_of(data, "assistants_seen", 1)
	_gadgets_seen = SaveRead.int_of(data, "gadgets_seen", 1)
	# Anciennes sauvegardes : on ne réannonce pas les gammes et agents déjà là.
	_robots_seen = SaveRead.int_of(data, "robots_seen", -1)
	_agents_seen = SaveRead.int_of(data, "agents_seen", -1)
	last_player_day = SaveRead.int_of(data, "last_player_day", -1)
	last_outage_day = SaveRead.int_of(data, "last_outage_day", -1)
	published = SaveRead.int_of(data, "published")
	backfires = SaveRead.int_of(data, "backfires")
	posts.clear()
	for raw: Dictionary in SaveRead.dicts(data, "posts"):
		posts.append(FeedPost.from_dict(raw))
