extends GutTest


func test_empty_rack_has_all_units_free() -> void:
	var layout: RackLayout = RackLayout.new()
	assert_eq(layout.free_units().size(), RackLayout.RACK_UNITS)


func test_place_occupies_every_unit_of_the_height() -> void:
	var layout: RackLayout = RackLayout.new()
	assert_eq(layout.place(4, &"server_2u", 2), "")
	assert_eq(layout.kind_at(4), &"server_2u")
	assert_eq(layout.kind_at(5), &"server_2u")
	assert_eq(layout.kind_at(6), &"")
	assert_eq(layout.free_units().size(), RackLayout.RACK_UNITS - 2)
	assert_eq(layout.placements(), {4: &"server_2u"})


func test_overlap_is_rejected_without_side_effect() -> void:
	var layout: RackLayout = RackLayout.new()
	layout.place(10, &"ups_3u", 3)
	var error: String = layout.place(12, &"server_2u", 2)
	assert_string_contains(error, "chevauche")
	assert_eq(layout.kind_at(13), &"")


func test_out_of_bounds_is_rejected() -> void:
	var layout: RackLayout = RackLayout.new()
	assert_string_contains(layout.place(41, &"server_2u", 2), "dépasse")
	assert_string_contains(layout.place(-1, &"server_1u", 1), "dépasse")
	assert_string_contains(layout.place(0, &"server_1u", 0), "invalide")
	assert_eq(layout.free_units().size(), RackLayout.RACK_UNITS)
