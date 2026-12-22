extends GutTest


func _lamp(position: Vector3, count: int) -> Placement:
	var placement: Placement = Placement.new()
	placement.prop_id = &"lamp_post"
	placement.position = position
	placement.repeat_count = count
	placement.repeat_step = Vector3(20, 0, 0)
	return placement


func test_every_lamp_gets_a_pool_of_light() -> void:
	var other: Placement = Placement.new()
	other.prop_id = &"bench"
	var placements: Array[Placement] = [_lamp(Vector3(-80, 0, -5.6), 9), other]
	assert_eq(StreetLighting.lamp_spots(placements).size(), 9, "Les répétitions comptent, le banc non.")
	var lighting: StreetLighting = StreetLighting.create(placements, true)
	add_child_autofree(lighting)
	assert_eq(lighting.light_count(), 9, "Une vraie lumière par lampe avec le rendu avancé.")
	var phone: StreetLighting = StreetLighting.create(placements, false)
	add_child_autofree(phone)
	assert_eq(phone.light_count(), 0, "Sur téléphone, seulement les halos au sol.")


func test_night_amount_follows_the_sky() -> void:
	NightGlass.set_night(1.0)
	assert_eq(NightGlass.amount, 1.0)
	NightGlass.set_night(0.0)
	assert_eq(NightGlass.amount, 0.0)
