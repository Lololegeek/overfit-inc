class_name PersonaPage
extends OsAppPage
## Page Persona : on y crée un assistant IA à son nom (caractère, talents,
## prix) qu'on vend en abonnement au grand public, et on suit ses abonnés.

const COLOR: Color = Color(0.96, 0.46, 0.7)

var _form: AssistantLaunchForm


func refresh() -> void:
	if _form != null and _form.get_parent() == self:
		remove_child(_form)
	OsStyle.clear(self)
	var store: ConsumerStore = _session.company.store
	var revenue: int = 0
	for assistant: ConsumerAssistant in store.assistants:
		revenue += assistant.last_revenue_cents
	var tiles: Array[Control] = [
		OsStyle.stat_tile("abonnés", str(store.subscribers()), COLOR),
		OsStyle.stat_tile("assistants", str(store.assistants.size()), OsStyle.TEXT),
		OsStyle.stat_tile("recette d'hier", Money.format(revenue), OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.PERSONA, "Votre assistant IA, vendu au grand public. Méga a Muze, vous aurez le vôtre. Avec plus de personnalité, et moins d'avocats.", tiles))
	if _form == null:
		_form = AssistantLaunchForm.new()
		_form.bind(_session)
		_form.message.connect(func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	add_child(_form)
	_form.rebuild()
	add_child(OsStyle.section("Vos assistants (%d / %d)" % [store.assistants.size(), _session.data.consumer.assistants.max_assistants]))
	if store.assistants.is_empty():
		add_child(OsStyle.label("Aucun assistant en vente. Le public parle encore à ses plantes.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	for assistant: ConsumerAssistant in store.assistants:
		add_child(AssistantCard.create(_session, assistant, func(text: String, is_error: bool) -> void: message.emit(text, is_error)))


func _exit_tree() -> void:
	if _form != null and _form.get_parent() == null:
		_form.free()
