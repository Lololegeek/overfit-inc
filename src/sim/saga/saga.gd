class_name Saga
extends RefCounted
## Avancement de la saga Alibubba : prochain chapitre, drapeaux posés par vos
## réponses, et bonus de fiabilité temporaire sur l'hébergeur de la saga.
## Un chapitre au plus par jour, dans l'ordre ; un chapitre dont le drapeau ne
## convient pas est sauté.

var next_index: int = 0
## Jour du dernier chapitre envoyé (-1 : aucun).
var last_day: int = -1
var flags: Array[StringName] = []
var boost_factor: float = 1.0
## Le bonus de fiabilité dure jusqu'à ce jour exclu.
var boost_until_day: int = 0
## Chapitres effectivement reçus (les chapitres sautés ne comptent pas).
var received: int = 0


func is_over(settings: SagaSettings) -> bool:
	return next_index >= settings.chapters.size()


func has_flag(flag: StringName) -> bool:
	return flags.has(flag)


## Drapeau posé quand l'employé de la saga travaille chez vous (saison 2).
const HIRED_FLAG: StringName = &"hired_jm"


## Pose `HIRED_FLAG` si l'employé de la saga est dans l'équipe (sauvegardes
## d'avant la saison 2, où l'embauche ne posait pas de drapeau).
func sync_hire(settings: SagaSettings, staff: Staff) -> void:
	if has_flag(HIRED_FLAG):
		return
	for employee: Employee in staff.employees:
		if employee.quirk_id == settings.hire_quirk:
			flags.append(HIRED_FLAG)
			return


## Facteur appliqué aux pannes de l'hébergeur de la saga le jour `day`.
func outage_factor(day: int) -> float:
	return boost_factor if day < boost_until_day else 1.0


## Envoie le chapitre suivant s'il est temps (au plus un par jour).
func tick(settings: SagaSettings, day: int) -> MailMessage:
	while not is_over(settings):
		var chapter: SagaChapter = settings.chapters[next_index]
		if (not chapter.requires_flag.is_empty() and not has_flag(chapter.requires_flag)) \
				or (not chapter.forbids_flag.is_empty() and has_flag(chapter.forbids_flag)):
			next_index += 1
			continue
		if day < chapter.min_day or (last_day >= 0 and day - last_day < chapter.min_gap_days):
			return null
		next_index += 1
		last_day = day
		received += 1
		return _mail(settings, chapter, day)
	return null


## Applique la réponse `choice_id` au mail de saga `mail`. Renvoie une erreur ou "".
func answer(company: Company, mail: MailMessage, choice_id: StringName, day: int, tick_value: int) -> String:
	var settings: SagaSettings = company.data.saga
	var chapter: SagaChapter = settings.find_chapter(mail.saga_chapter)
	var choice: SagaChoice = chapter.find_choice(choice_id) if chapter != null else null
	if choice == null or not mail.awaits_answer():
		return "Cette réponse n'est plus possible. Jean-Michel a déjà classé le dossier (dans le frigo)."
	if choice.cash_cents < 0 and not company.ledger.can_afford(-choice.cash_cents):
		return "Pas assez de trésorerie. Même Alibubba ne fait pas crédit (sauf aux pigeons)."
	if choice.cash_cents > 0:
		company.ledger.credit(choice.cash_cents, &"saga", "Alibubba : %s" % choice.label, tick_value)
	elif choice.cash_cents < 0:
		company.ledger.debit(-choice.cash_cents, &"saga", "Alibubba : %s" % choice.label, tick_value)
	if not is_zero_approx(choice.reputation):
		company.reputation.change(choice.reputation)
	if choice.outage_days > 0:
		boost_factor = choice.outage_factor
		boost_until_day = day + choice.outage_days
	if not choice.flag.is_empty() and not has_flag(choice.flag):
		flags.append(choice.flag)
	if choice.hire:
		company.staff.add_special(settings.hire_name, settings.hire_role, settings.hire_quirk, settings.hire_salary_cents, day)
		company.stats.staff_hired += 1
	mail.answer = "Votre réponse : %s\n\n%s" % [choice.label, choice.reply]
	mail.read = true
	return ""


func _mail(settings: SagaSettings, chapter: SagaChapter, day: int) -> MailMessage:
	var mail: MailMessage = MailMessage.new(chapter.from_name if not chapter.from_name.is_empty() else settings.from_name,
			chapter.from_address if not chapter.from_address.is_empty() else settings.from_address,
			chapter.subject, chapter.body, day)
	mail.saga_chapter = chapter.id
	for choice: SagaChoice in chapter.choices:
		mail.choices.append(MailChoice.new(choice.id, choice.label))
	return mail


func to_dict() -> Dictionary:
	var names: Array[String] = []
	for flag: StringName in flags:
		names.append(String(flag))
	return {"next_index": next_index, "last_day": last_day, "flags": names,
			"boost_factor": boost_factor, "boost_until_day": boost_until_day, "received": received}


func load_dict(data: Dictionary) -> void:
	next_index = maxi(0, SaveRead.int_of(data, "next_index"))
	last_day = SaveRead.int_of(data, "last_day", -1)
	flags.clear()
	for flag: String in SaveRead.texts(data, "flags"):
		flags.append(StringName(flag))
	boost_factor = SaveRead.float_of(data, "boost_factor", 1.0)
	boost_until_day = SaveRead.int_of(data, "boost_until_day")
	# Vieilles sauvegardes : on estime avec l'avancement (qui compte aussi les sautés).
	received = SaveRead.int_of(data, "received", next_index)
