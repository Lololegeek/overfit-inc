extends GutTest
## Intérieurs des boutiques : chaque boutique a ses revêtements et des rayons
## garnis, le comptoir est un vrai meuble sans ordinateur posé dessus, et un
## revêtement inconnu est signalé.

const STOCKED: Array[StringName] = [&"shelf_tabac", &"shelf_grocery", &"shelf_cleaning", &"shelf_tech",
		&"shelf_parcels", &"shop_bookshelf"]

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func test_every_shop_has_its_own_style_and_stocked_shelves() -> void:
	var floors: Dictionary[StringName, bool] = {}
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		floors[building.inside.ground] = true
		var stocked: int = 0
		for placement: Placement in building.interior:
			if STOCKED.has(placement.prop_id):
				stocked += 1
		assert_gte(stocked, 2, "%s doit avoir des rayons garnis" % building.id)
	assert_gte(floors.size(), 3, "Les boutiques ne doivent pas toutes avoir le même sol.")


func test_nothing_is_left_on_the_counter() -> void:
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		for placement: Placement in building.interior:
			var on_counter: bool = absf(placement.position.y - ShopInterior.COUNTER_TOP) < 0.1 \
					and absf(placement.position.z - ShopInterior.COUNTER_AT.z) < 0.6
			if on_counter:
				assert_false([&"crt_tv", &"laptop"].has(placement.prop_id),
						"Plus d'ordinateur sur le comptoir de %s" % building.id)


func test_unknown_surface_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	var style: InteriorStyle = InteriorStyle.from_dict({"inside": {"floor": "lave", "wainscot": "wood_panels"}},
			"test", reader)
	assert_eq(reader.errors().size(), 1, "\n".join(reader.errors()))
	assert_eq(style.ground, InteriorStyle.DEFAULT_FLOOR)
	assert_true(style.has_wainscot())


func test_tabac_interior_builds_counter_register_and_wainscot() -> void:
	var tabac: BuildingDef = null
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		if building.id == &"shop_crypto_tabac":
			tabac = building
	assert_not_null(tabac)
	var root: Node3D = Node3D.new()
	add_child_autofree(root)
	ShopInterior.build(root, tabac, FacadeLayout.plan(tabac), _world.props, _world.people)
	var interior: Node3D = root.get_node("Interior")
	assert_not_null(interior.find_child("Counter*", false, false), "Le comptoir doit être posé")
	assert_not_null(interior.find_child("CashRegister*", false, false), "La caisse doit être posée")
	assert_eq(tabac.inside.wainscot, &"wood_panels")
	assert_eq(interior.get_node("Furniture").get_child_count(), tabac.interior.size())
