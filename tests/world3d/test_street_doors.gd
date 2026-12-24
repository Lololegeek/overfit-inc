extends GutTest
## Devant chaque porte de la rue, rien de haut ne bouche la vue en sortant.

const CLEAR_WIDTH: float = 1.6
const CLEAR_DEPTH: float = 5.0
const TALL: Array[StringName] = [&"lamp_post", &"traffic_light", &"tree", &"bus_stop"]


func test_nothing_tall_stands_right_in_front_of_a_door() -> void:
	var world: WorldData = WorldData.load_all()
	for building: BuildingDef in world.street.buildings:
		var front: Vector3 = building.door_front()
		var outward: Vector3 = Basis(Vector3.UP, deg_to_rad(building.rotation_y)) * Vector3.BACK
		for placement: Placement in world.street.placements:
			if not TALL.has(placement.prop_id):
				continue
			for spot: Vector3 in placement.positions():
				var offset: Vector3 = spot - front
				var ahead: float = offset.dot(outward)
				var side: float = absf(offset.dot(outward.cross(Vector3.UP)))
				assert_false(ahead > -0.5 and ahead < CLEAR_DEPTH and side < CLEAR_WIDTH,
						"%s devant la porte de %s (%.1f m devant, %.1f m de côté)" % [placement.prop_id, building.id, ahead, side])
