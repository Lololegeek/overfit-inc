extends GutTest
## Squat de Stealth Labs : il est construit avec son poêle allumé, et son
## laptop ouvre les « deals » du squat (street_shops.json).

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func test_squat_laptop_opens_its_deals() -> void:
	var squat: BuildingDef = _world.street.find_ref(&"squat", &"stealth_squat")
	assert_not_null(squat, "Le squat doit pointer vers ses deals")
	var root: Node3D = Node3D.new()
	add_child_autofree(root)
	SquatInterior.build(root, squat, FacadeLayout.plan(squat), _world.props, _world.people)
	var interior: Node3D = root.get_node("Interior")
	var deal: Interactable = interior.get_node_or_null("Vendor") as Interactable
	assert_not_null(deal, "Le laptop doit être interactif")
	if deal != null:
		assert_eq(deal.get_meta(BuildingBuilder.REF_META), &"stealth_squat")
		assert_eq(deal.action, ShopInterior.COUNTER_ACTION)
	assert_not_null(interior.get_node_or_null("StoveGlow"), "Le poêle éclaire la pièce")
