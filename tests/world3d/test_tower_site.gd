extends GutTest
## Le Gratte-Cloud et les Folies dans la rue : un étage par étage payé, une grue
## pendant les travaux, chaque Folie achetée visible, sans rien reconstruire.

var _data: GameData
var _props: PropCatalog
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()
	_props = WorldData.load_all().props


func before_each() -> void:
	_company = Company.create(_data, 5)
	_company.goals.enabled = false
	_company.tier.index = 4
	_company.ledger.credit(400_000_000_00, &"test", "test", 0)


func test_every_layout_can_be_built() -> void:
	for floor_def: TowerFloorDef in _data.tower.floors:
		for option: TowerOptionDef in floor_def.options:
			_company.tower.floors.clear()
			for below: int in _data.tower.floors.find(floor_def):
				_company.tower.floors.append(_data.tower.floors[below].options[0].id)
			_company.tower.floors.append(option.id)
			var site: TowerSite = TowerSite.create(_props)
			add_child_autofree(site)
			site.sync(_company)
			assert_not_null(site.find_child("Floor%d" % (_company.tower.height() - 1), true, false), String(option.id))


func test_the_crane_is_there_only_during_works() -> void:
	var site: TowerSite = TowerSite.create(_props)
	add_child_autofree(site)
	site.sync(_company)
	assert_null(site.find_child("Crane", true, false))
	_company.tower.floors.append(_data.tower.floors[0].options[0].id)
	_company.tower.start(_company, 1, _data.tower.floors[1].options[0].id, 0, 0)
	site.sync(_company)
	await wait_process_frames(2)
	assert_not_null(site.find_child("Crane", true, false))


func test_every_folly_shows_up_once() -> void:
	var follies: StreetFollies = StreetFollies.create(_props)
	add_child_autofree(follies)
	follies.sync(_company)
	assert_eq(follies.shown().size(), 0, "Rien d'acheté, rien dehors.")
	for def: MegaprojectDef in _data.megaprojects.projects:
		_company.megaprojects.owned.append(def.id)
	follies.sync(_company)
	assert_eq(follies.shown().size(), _data.megaprojects.projects.size(), "Chaque Folie a son décor.")
	var statue: Node3D = follies.find(&"founder_statue")
	follies.sync(_company)
	assert_eq(follies.find(&"founder_statue"), statue, "On ne reconstruit pas ce qui est là.")
	_company.megaprojects.owned.clear()
	follies.sync(_company)
	assert_eq(follies.shown().size(), 0, "Nouvelle partie, rue propre.")
