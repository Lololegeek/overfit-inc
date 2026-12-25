extends GutTest
## Le levier du casque : une position, une allure, et il la garde.


func _drive(lever: CruiseLever, car: CarPhysics, seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		car.step(lever.pedal(car.speed), 0.0, 1.0 / 60.0)


func test_the_car_reaches_and_keeps_the_wanted_speed() -> void:
	var lever: CruiseLever = CruiseLever.new()
	var car: CarPhysics = CarPhysics.new()
	lever.move_to(0.6)
	_drive(lever, car, 12.0)
	assert_almost_eq(car.speed, lever.target(), 0.6)
	lever.move_to(0.3)
	_drive(lever, car, 8.0)
	assert_almost_eq(car.speed, lever.target(), 0.6, "ralentit quand on ramène le levier")


func test_neutral_stops_the_car_both_ways() -> void:
	var lever: CruiseLever = CruiseLever.new()
	var car: CarPhysics = CarPhysics.new()
	for start: float in [12.0, -4.0]:
		car.speed = start
		_drive(lever, car, 8.0)
		assert_almost_eq(car.speed, 0.0, 0.05)


func test_pulling_goes_backwards() -> void:
	var lever: CruiseLever = CruiseLever.new()
	var car: CarPhysics = CarPhysics.new()
	lever.move_to(-0.7)
	_drive(lever, car, 8.0)
	assert_almost_eq(car.speed, lever.target(), 0.6)
	assert_lt(car.speed, -2.0)


func test_notches_are_felt() -> void:
	var lever: CruiseLever = CruiseLever.new()
	assert_false(lever.move_to(0.05), "dans le point mort")
	assert_true(lever.move_to(0.2), "sortie du point mort")
	assert_false(lever.move_to(0.21))
	assert_true(lever.move_to(-0.2))
	assert_true(lever.label().begins_with("Recule"))
