extends GutTest
## Intérieurs des boutiques : chaque boutique a ses revêtements et des rayons
## garnis, le comptoir est un vrai meuble sans ordinateur posé dessus, et un
## revêtement inconnu est signalé.

const STOCKED: Array[StringName] = [&"shelf_tabac", &"shelf_grocery", &"shelf_cleaning", &"shelf_tech",
		&"shelf_parcels", &"shop_bookshelf", &"kevin_gpu_wall", &"kevin_mining_rig", &"kebab_backline",
		&"drinks_fridge", &"tabac_wall", &"press_rack", &"review_files", &"phone_farm", &"parcel_rack",
		&"parcel_lockers", &"garment_conveyor", &"linen_shelf", &"idea_wall", &"plant_wall"]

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


func test_every_shop_has_its_own_counter_and_front() -> void:
	var counters: Dictionary[StringName, bool] = {}
	var signs: Dictionary[StringName, bool] = {}
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		counters[building.inside.counter] = true
		signs[building.front.sign_prop] = true
		assert_false(building.front.style.is_empty(), "%s doit avoir sa devanture" % building.id)
	var shops: int = _world.street.find_kind(&"shop").size()
	assert_eq(counters.size(), shops, "Un comptoir par boutique")
	assert_eq(signs.size(), shops, "Une enseigne par boutique")


## Du trottoir au vendeur, rien ne barre le passage : la porte, puis l'allée.
func test_the_way_to_the_vendor_is_clear() -> void:
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		var layout: FacadeLayout = FacadeLayout.plan(building)
		var door_x: float = layout.door.get_center().x
		var depth: float = InteriorShell.inner_size(building, layout).y
		var aisle: Rect2 = Rect2(door_x - 0.35, depth - 2.4, 0.7, 2.4)
		for placement: Placement in building.interior:
			var prop: PropDef = _world.props.find(placement.prop_id)
			if prop == null or not prop.solid or placement.position.y > 0.5:
				continue
			var turn: Basis = Basis(Vector3.UP, deg_to_rad(placement.rotation_y))
			var box: AABB = Transform3D(turn, placement.position) * prop.bounds()
			var ground: Rect2 = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			assert_false(ground.intersects(aisle), "%s : %s bloque l'entrée" % [building.id, placement.prop_id])


func test_nothing_is_left_on_the_counter() -> void:
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		for placement: Placement in building.interior:
			var on_counter: bool = absf(placement.position.y - ShopInterior.COUNTER_TOP) < 0.1 \
					and absf(placement.position.z - ShopInterior.COUNTER_AT.z) < 0.6
			assert_false(on_counter and [&"crt_tv", &"laptop"].has(placement.prop_id),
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
	assert_not_null(interior.find_child("TabacCounter*", false, false), "Le comptoir doit être posé")
	assert_not_null(interior.get_node_or_null("Vendor"), "On parle au vendeur au comptoir")
	assert_eq(tabac.inside.wainscot, &"wood_panels")
	assert_eq(interior.get_node("Furniture").get_child_count(), tabac.interior.size())


func test_interiors_are_not_drawn_from_afar() -> void:
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		var root: Node3D = BuildingBuilder.build(building, _world.props, _world.people)
		add_child_autofree(root)
		for node: Node in root.get_node("Interior").find_children("*", "GeometryInstance3D", true, false):
			var geometry: GeometryInstance3D = node as GeometryInstance3D
			assert_between(geometry.visibility_range_end, 0.1, InteriorShell.DRAW_DISTANCE,
					"%s : %s dessiné de trop loin" % [building.id, geometry.name])
			assert_eq(geometry.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
					"%s : %s projette une ombre que personne ne voit" % [building.id, geometry.name])
		return


func test_windows_switch_to_a_simple_version_far_away() -> void:
	var window: PropDef = _world.props.find(&"window")
	assert_eq(window.far, &"window_far")
	var building: BuildingDef = _world.street.find_kind(&"site")[1]
	var root: Node3D = BuildingBuilder.build(building, _world.props, _world.people)
	add_child_autofree(root)
	var near: Node3D = root.get_node_or_null("WindowRow") as Node3D
	var far: Node3D = root.get_node_or_null("WindowFarRow") as Node3D
	assert_not_null(near, building.id)
	assert_not_null(far, building.id)
	if near == null or far == null:
		return
	var near_piece: GeometryInstance3D = near.get_child(0) as GeometryInstance3D
	var far_piece: GeometryInstance3D = far.get_child(0) as GeometryInstance3D
	assert_eq(near_piece.visibility_range_end, window.far_at)
	assert_eq(far_piece.visibility_range_begin, window.far_at)
