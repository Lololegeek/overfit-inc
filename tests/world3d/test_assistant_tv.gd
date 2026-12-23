extends GutTest
## Vieille télé du garage : éteinte sans assistant, puis le visage et le nom
## du premier assistant en ligne.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _assistant(id: int, assistant_name: String, online: bool) -> ConsumerAssistant:
	var assistant: ConsumerAssistant = ConsumerAssistant.new()
	assistant.id = id
	assistant.name = assistant_name
	assistant.persona_id = &"pote"
	assistant.online = online
	return assistant


func test_tv_shows_the_first_online_assistant() -> void:
	var company: Company = Company.create(_data, 12)
	var tv: AssistantTv = AssistantTv.new()
	add_child_autofree(tv)
	tv.sync(company)
	assert_false(tv.is_on(), "Télé éteinte sans assistant.")
	company.store.assistants.append(_assistant(1, "Plume", false))
	company.store.assistants.append(_assistant(2, "Brioche", true))
	tv.sync(company)
	assert_true(tv.is_on())
	assert_eq(tv.shown_name(), "Brioche", "L'assistant en ligne passe à l'écran.")
	company.store.assistants.clear()
	tv.sync(company)
	assert_false(tv.is_on(), "Plus d'assistant : la télé s'éteint.")
