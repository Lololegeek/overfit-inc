extends GutTest
## L'étagère des prototypes du garage montre un modèle 3D par gadget conçu,
## et chaque forme se construit sans erreur.


func test_every_form_builds_a_model() -> void:
	var data: GameData = GameData.load_all()
	var all_options: Array[StringName] = []
	for option: GadgetOption in data.consumer.gadgets.options:
		all_options.append(option.id)
	for form: GadgetForm in data.consumer.gadgets.forms:
		var model: Node3D = GadgetModel.build(form.look, form.color, all_options)
		assert_gt(model.get_child_count(), 2, "%s a des pièces" % form.id)
		model.free()


func test_shelf_follows_the_designs() -> void:
	var data: GameData = GameData.load_all()
	var company: Company = Company.create(data, 3)
	company.tier.index = 3
	company.ledger.credit(100_000_00, &"t", "t", 0)
	company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	AssistantDesk.launch(company, "Mimi", &"pote", [], Company.HOME_DEPLOYMENT, 1000, 0)
	var shelf: GadgetShelf = GadgetShelf.new()
	add_child_autofree(shelf)
	shelf.sync(company)
	assert_eq(shelf.shown(), 0)
	var assistant_id: int = company.store.assistants[0].id
	GadgetDesk.design(company, "Bibou", &"breloque", [&"oled"], assistant_id, 9900, 0)
	GadgetDesk.design(company, "Zieuteur", &"lunettes", [&"camera"], assistant_id, 39900, 0)
	shelf.sync(company)
	await wait_process_frames(1)
	assert_eq(shelf.shown(), 2)
	assert_not_null(shelf.find_child("Tag", true, false))
