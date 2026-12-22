extends GutTest


func _building(width: float) -> SkylinePlan.Building:
	var building: SkylinePlan.Building = SkylinePlan.Building.new()
	building.x = 0.0
	building.width = width
	building.floors = 3
	building.shop = SkylinePlan.SHOPS[0]
	return building


func test_shopfront_has_glass_door_and_frame() -> void:
	var details: Array[Array] = []
	var panes: Array[Array] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	ShopfrontKit.add(details, panes, Transform3D.IDENTITY, _building(7.0), rng)
	assert_eq(panes.size(), 2, "Une vitrine et une porte vitrée.")
	assert_gt(details.size(), 8, "Piliers, enseigne, cadre et meneaux, pas un aplat.")


func test_shopfront_stays_on_its_facade() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for seed_value: int in 20:
		var details: Array[Array] = []
		var panes: Array[Array] = []
		rng.seed = seed_value
		ShopfrontKit.add(details, panes, Transform3D.IDENTITY, _building(4.5), rng)
		for entry: Array in details + panes:
			var origin: Vector3 = (entry[0] as Transform3D).origin
			assert_between(origin.x, -2.3, 2.3, "Rien ne déborde sur le voisin.")
			assert_between(origin.y, 0.0, SkylinePlan.GROUND_FLOOR, "Tout tient dans le rez-de-chaussée.")
			assert_between(origin.z, 0.0, 2.0, "Devant la façade, pas dedans.")
