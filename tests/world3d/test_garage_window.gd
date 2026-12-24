extends GutTest
## La fenêtre du garage suit le jour.

func test_daylight_enters_by_the_window() -> void:
	var window: GarageWindow = GarageWindow.new()
	add_child_autofree(window)
	window.apply_hour(13.0)
	var noon: float = window.brightness()
	window.apply_hour(8.0)
	var morning: float = window.brightness()
	window.apply_hour(23.0)
	assert_gt(noon, morning)
	assert_gt(morning, 0.0)
	assert_eq(window.brightness(), 0.0, "la nuit, seules les lampes éclairent")
