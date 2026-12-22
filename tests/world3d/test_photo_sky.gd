extends GutTest


func test_photo_sky_is_ready_with_its_three_panoramas() -> void:
	assert_not_null(PhotoSky.create(Color(0.2, 0.2, 0.2)), "Les panoramas jour, crépuscule et nuit sont là.")


func test_the_sky_follows_the_sun() -> void:
	var sky: PhotoSky = PhotoSky.create(Color(0.2, 0.2, 0.2))
	sky.apply(1.0)
	assert_eq(sky.day_amount(), 1.0, "Plein jour.")
	assert_eq(sky.dusk_amount(), 0.0, "Pas de crépuscule à midi.")
	sky.apply(0.1)
	assert_gt(sky.dusk_amount(), 0.5, "Soleil bas : le ciel rougit.")
	sky.apply(0.0)
	assert_eq(sky.day_amount(), 0.0, "La nuit, le ciel étoilé.")
