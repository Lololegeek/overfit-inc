extends GutTest
## Devantures des immeubles mitoyens : découpe en travées et pose dans la rue.


func test_bays_cover_the_facade_with_one_door() -> void:
	for width: float in [2.8, 4.8, 6.8, 9.0, 12.0]:
		var bays: Array[InfillShopfronts.Bay] = InfillShopfronts.bays(width, false)
		var covered: float = 0.0
		var doors: int = 0
		for bay: InfillShopfronts.Bay in bays:
			covered += bay.stretch * InfillShopfronts.BAY
			doors += 1 if bay.is_door else 0
			assert_between(bay.stretch, 0.6, 1.4, "Pas de vitrine écrasée ou étirée à %.1f m" % width)
		assert_almost_eq(covered, width, 0.001)
		assert_eq(doors, 1)
		assert_true(bays.back().is_door)
		assert_eq(InfillShopfronts.bays(width, true).front().is_door, true)


func test_the_street_has_named_neighbour_shops() -> void:
	var world: WorldData = WorldData.load_all()
	assert_gte(world.street.infill_shops.size(), 6)
	var parent: Node3D = Node3D.new()
	add_child_autofree(parent)
	var skyline: Node3D = SkylineBuilder.build(parent, world.street.bounds, world.street.ground_size,
			world.street.road_width, world.street.buildings, world.street.infill_shops, world.props)
	var fronts: Array[Node] = skyline.find_children("Shopfront*", "Node3D", false, false)
	assert_gte(fronts.size(), 8, "Les trous de la rue sont comblés par de vrais commerces")
	for front: Node in fronts:
		assert_not_null(front.get_node_or_null("Lettering"), "Chaque commerce a son nom")


func test_unknown_display_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	InfillShopDef.from_dict({"name": "TEST", "style": "carton", "display": "rien"}, "test", reader, PropCatalog.new())
	assert_eq(reader.errors().size(), 2, "\n".join(reader.errors()))
