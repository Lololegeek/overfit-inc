extends GutTest
## Mégaprojets de fin de partie : palier requis, prix débité, effets
## permanents sur l'entreprise, sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 91)
	_company.goals.enabled = false


func _rich(tier_index: int) -> void:
	_company.tier.index = tier_index
	_company.ledger.credit(10_000_000 * 100, &"test", "héritage", 0)


func test_megaproject_data_is_valid() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	assert_gte(_data.megaprojects.projects.size(), 8)
	for project: MegaprojectDef in _data.megaprojects.projects:
		assert_gte(project.price_cents, 100_000 * 100, "%s doit coûter cher" % project.id)
		assert_false(project.buy_lines.is_empty(), "%s n'a pas de réplique" % project.id)


func test_locked_below_the_tier_and_without_money() -> void:
	assert_ne(_company.buy_megaproject(&"garden_reactor", 0), "", "Palier trop bas.")
	_company.tier.index = 4
	assert_ne(_company.buy_megaproject(&"garden_reactor", 0), "", "Pas assez d'argent.")
	assert_ne(_company.buy_megaproject(&"yacht", 0), "", "Inconnu.")
	assert_true(_company.megaprojects.owned.is_empty())


func test_buying_debits_and_applies_permanent_effects() -> void:
	_rich(4)
	var before: int = _company.ledger.balance_cents()
	var outage_before: float = _company.outage_multiplier()
	var lab_before: float = _company.lab_speed_multiplier()
	assert_eq(_company.buy_megaproject(&"moon_datacenter", 0), "")
	assert_eq(_company.ledger.balance_cents(), before - _data.megaprojects.find(&"moon_datacenter").price_cents)
	assert_almost_eq(_company.outage_multiplier(), outage_before * 0.5, 0.0001)
	assert_almost_eq(_company.lab_speed_multiplier(), lab_before * 1.3, 0.0001)
	assert_almost_eq(_company.megaproject_factor(&"electricity"), 0.7, 0.0001)
	assert_ne(_company.buy_megaproject(&"moon_datacenter", 1), "", "Un seul exemplaire.")


func test_factors_stack_across_projects() -> void:
	_rich(4)
	assert_eq(_company.buy_megaproject(&"garden_reactor", 0), "")
	assert_eq(_company.buy_megaproject(&"moon_datacenter", 0), "")
	assert_almost_eq(_company.megaproject_factor(&"electricity"), 0.35, 0.0001)
	assert_almost_eq(_company.megaproject_factor(&"pay"), 1.0, 0.0001)


func test_one_shot_effects_change_reputation_and_hype() -> void:
	_rich(4)
	var reputation: float = _company.reputation.value()
	var hype: float = _company.funding.hype
	assert_eq(_company.buy_megaproject(&"buy_pioupiou", 0), "")
	assert_lt(_company.reputation.value(), reputation)
	assert_gt(_company.funding.hype, hype)


func test_late_follies_give_a_listed_company_something_to_spend() -> void:
	var total: int = 0
	for project: MegaprojectDef in _data.megaprojects.projects:
		total += project.price_cents
	assert_gte(total, 50_000_000 * 100, "Après l'entrée en Bourse (environ 30 M€), il reste de quoi rêver.")
	_rich(4)
	_company.ledger.credit(40_000_000 * 100, &"test", "IPO", 0)
	var pay: float = _company.megaproject_factor(&"pay")
	assert_eq(_company.buy_megaproject(&"chip_fab", 0), "")
	assert_eq(_company.buy_megaproject(&"agi_announcement", 0), "")
	assert_almost_eq(_company.megaproject_factor(&"electricity"), 0.75, 0.0001)
	assert_almost_eq(_company.megaproject_factor(&"pay"), pay * 1.15, 0.0001)


func test_owned_projects_survive_a_save() -> void:
	_rich(4)
	assert_eq(_company.buy_megaproject(&"overlink", 0), "")
	var copy: Company = CompanyCodec.decode(JSON.parse_string(JSON.stringify(CompanyCodec.encode(_company))), _data)
	assert_true(copy.megaprojects.owns(&"overlink"))
	assert_almost_eq(copy.megaproject_factor(&"offers"), 1.25, 0.0001)
	var old: Dictionary = CompanyCodec.encode(Company.create(_data, 1))
	old.erase("megaprojects")
	assert_true(CompanyCodec.decode(old, _data).megaprojects.owned.is_empty(), "Les vieilles sauvegardes restent lisibles.")
