extends GutTest
## Déploiement d'un modèle sur tous les serveurs d'un lieu d'un coup.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 31)
	_company.goals.enabled = false
	_company.ledger.credit(50_000_000_00, &"test", "Héritage", 0)
	_company.tier.index = 2
	assert_eq(_company.buy_site(&"warehouse", 0), "")


func test_every_server_of_the_site_gets_the_model() -> void:
	for i: int in 4:
		assert_eq(_company.build_server(&"warehouse", &"h110", 1, 0, 0), "")
	var home_model: StringName = _company.find_deployment(Company.HOME_DEPLOYMENT).model_id
	var result: SiteDeploy = _company.deploy_site(&"warehouse", &"qwan_2_5_7b", &"q4")
	assert_eq(result.error, "")
	assert_eq(result.loaded.size(), 4)
	for deployment: Deployment in _company.bought_servers():
		assert_eq(deployment.model_id, &"qwan_2_5_7b")
		assert_eq(deployment.quant_id, &"q4")
	assert_eq(_company.find_deployment(Company.HOME_DEPLOYMENT).model_id, home_model, "Le PC du garage n'est pas touché.")
	assert_string_contains(result.summary("Qwan", "Q4"), "4 serveurs")


func test_servers_too_small_keep_their_model() -> void:
	assert_eq(_company.build_server(&"warehouse", &"h110", 2, 0, 0), "")
	assert_eq(_company.build_server(&"warehouse", &"rtx_4060", 1, 0, 0), "")
	var small: Deployment = _company.bought_servers()[1]
	var result: SiteDeploy = _company.deploy_site(&"warehouse", &"qwan_2_5_32b", &"q4")
	assert_eq(result.loaded.size(), 1)
	assert_eq(result.skipped.size(), 1)
	assert_true(result.skipped.has(small))
	assert_eq(small.model_id, &"")
	assert_string_contains(result.summary("Qwan 32B", "Q4"), "Trop gros pour 1")


func test_an_empty_or_unknown_site_is_an_error() -> void:
	assert_ne(_company.deploy_site(&"warehouse", &"qwan_2_5_7b", &"q4").error, "")
	assert_ne(_company.deploy_site(&"lake_datacenter", &"qwan_2_5_7b", &"q4").error, "")
	assert_ne(_company.deploy_site(&"warehouse", &"nope", &"q4").error, "")
