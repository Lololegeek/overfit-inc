extends GutTest


func test_night_has_no_sun() -> void:
	assert_eq(DaylightCycle.intensity_at(2.0), 0.0)
	assert_eq(DaylightCycle.intensity_at(23.0), 0.0)


func test_sun_peaks_mid_day() -> void:
	var noon: float = (DaylightCycle.SUNRISE_HOUR + DaylightCycle.SUNSET_HOUR) / 2.0
	assert_almost_eq(DaylightCycle.intensity_at(noon), 1.0, 0.0001)
	assert_lt(DaylightCycle.intensity_at(7.5), DaylightCycle.intensity_at(11.0))
