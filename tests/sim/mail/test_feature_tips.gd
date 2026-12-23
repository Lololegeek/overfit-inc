extends GutTest
## Mails « astuce » de Kévin : une fois chacun, au bon palier, pas pour un
## joueur qui se sert déjà des applis, et gardés dans la sauvegarde.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _subjects(company: Company) -> Array[String]:
	var subjects: Array[String] = []
	for message: MailMessage in company.mailbox.messages():
		if message.from_name == FeatureTips.SENDER:
			subjects.append(message.subject)
	return subjects


func test_tips_arrive_once_at_the_right_tier() -> void:
	var company: Company = Company.create(_data, 3)
	assert_null(FeatureTips.end_day(company, 1), "Rien au palier Garage.")
	company.tier.index = 1
	assert_not_null(FeatureTips.end_day(company, 2))
	assert_null(FeatureTips.end_day(company, 3), "Une seule fois.")
	company.tier.index = 3
	assert_not_null(FeatureTips.end_day(company, 4), "La deuxième astuce au palier Scale-up ou plus.")
	assert_eq(_subjects(company).size(), 2)
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(company), _data)
	assert_null(FeatureTips.end_day(restored, 5), "Les astuces envoyées sont sauvegardées.")


func test_no_tip_for_apps_already_in_use() -> void:
	var company: Company = Company.create(_data, 3)
	company.tier.index = 1
	company.agents._next_id = 2
	company.store.next_assistant_id = 2
	assert_null(FeatureTips.end_day(company, 2))
	assert_eq(_subjects(company).size(), 0)
