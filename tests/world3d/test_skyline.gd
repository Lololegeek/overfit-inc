extends GutTest


func test_rows_are_continuous_town_buildings() -> void:
	var row: Array[SkylinePlan.Building] = SkylinePlan.row(-100.0, 100.0, 7)
	assert_gt(row.size(), 8, "Une rangée de vraie ville, pas trois blocs.")
	for building: SkylinePlan.Building in row:
		assert_between(building.floors, 3, 13)
		assert_gt(building.window_columns(), 0)
	assert_lte(row[0].x - row[0].width * 0.5, -99.9, "La rangée commence au bord.")
	assert_gte(row[-1].x + row[-1].width * 0.5, 100.0, "Et va jusqu'au bout.")


func test_every_floor_has_its_windows() -> void:
	var building: SkylinePlan.Building = SkylinePlan.row(0.0, 12.0, 3)[0]
	var windows: Array[Vector3] = SkylinePlan.windows(building)
	assert_eq(windows.size(), building.floors * building.window_columns())
	for window: Vector3 in windows:
		assert_gt(window.y, SkylinePlan.GROUND_FLOOR, "Pas de fenêtre d'étage au rez-de-chaussée.")


func test_box_batch_merges_boxes_into_one_mesh() -> void:
	var batch: BoxBatch = BoxBatch.new()
	batch.add(Transform3D.IDENTITY, Vector3(2, 3, 4), Color.RED)
	batch.add(Transform3D(Basis.IDENTITY, Vector3(10, 0, 0)), Vector3.ONE, Color.BLUE)
	assert_eq(batch.box_count(), 2)
	var mesh: ArrayMesh = batch.commit()
	assert_eq(mesh.get_surface_count(), 1, "Un seul appel de dessin.")
	var box: AABB = mesh.get_aabb()
	assert_almost_eq(box.size.x, 11.5, 0.001)
	assert_almost_eq(box.size.y, 3.0, 0.001)


func test_skyline_closes_both_ends_of_the_street() -> void:
	var rows: Array[SkylineBuilder.Row] = SkylineBuilder.plan_rows(Rect2(-90, -25, 180, 54), Vector2(260, 150), 10.0)
	assert_eq(rows.size(), 8, "Deux rangées le long de la rue, deux de part et d'autre de chaque bout, une qui ferme chaque bout.")


func test_street_skyline_is_batched() -> void:
	var parent: Node3D = Node3D.new()
	add_child_autofree(parent)
	var skyline: Node3D = SkylineBuilder.build(parent, Rect2(-90, -25, 180, 54), Vector2(260, 150), 10.0)
	assert_lt(skyline.get_child_count(), 16, "Quelques maillages pour tout le fond de la rue.")
	var panes: MultiMeshInstance3D = skyline.get_node("Panes") as MultiMeshInstance3D
	assert_gt(panes.multimesh.instance_count, 300, "Des centaines de fenêtres.")


func test_fence_runs_skip_tiny_pieces() -> void:
	var fence: FenceBatch = FenceBatch.new()
	fence.add_run(Vector3.ZERO, Vector3(10, 0, 0))
	fence.add_run(Vector3.ZERO, Vector3(0.2, 0, 0))
	assert_eq(fence.run_count(), 1)
	var parent: Node3D = Node3D.new()
	add_child_autofree(parent)
	var built: Node3D = fence.build(parent)
	assert_not_null(built.get_node("Railings"), "Grille en fer.")
	assert_not_null(built.get_node("Pillars"), "Piliers de pierre.")


func test_gaps_between_street_buildings_are_filled_but_not_the_square() -> void:
	var spans: Array[Vector2] = [Vector2(-65, -55), Vector2(-49, -41), Vector2(-38, -30), Vector2(14, 22)]
	var holes: Array[Vector2] = SkylinePlan.gaps(spans)
	assert_eq(holes.size(), 2, "Les trous de 6 m et de 3 m se comblent, le square de 44 m reste ouvert.")
