extends GutTest
## Fusion des petits morceaux des modèles glb (`ModelCache._merged`) : moins
## de morceaux, mais les peintures, vitres et affiches restent à part.

const CAR: String = "res://assets/models/street/parked_car.glb"
## Modèle encore découpé en nombreux morceaux (boutons, grilles, porte).
const STOVE: String = "res://assets/models/street/shop/kitchen_stove.glb"


func _raw_pieces(path: String) -> int:
	var root: Node = (load(path) as PackedScene).instantiate()
	var count: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh != null:
			count += 1
	root.free()
	return count


func test_a_model_in_many_parts_ends_with_fewer_pieces() -> void:
	assert_lt(ModelCache.pieces(STOVE).size(), _raw_pieces(STOVE), "les petits morceaux sont fusionnés")


func test_a_parked_car_keeps_its_paint() -> void:
	var pieces: Array = ModelCache.pieces(CAR)
	assert_lte(pieces.size(), _raw_pieces(CAR), "la fusion n'ajoute pas de morceaux")
	var painted: int = 0
	for piece: ModelCache.Piece in pieces:
		painted += piece.paint_surfaces.size()
		for surface: int in piece.paint_surfaces:
			assert_true(piece.mesh.surface_get_material(surface).resource_name.begins_with(ModelCache.PAINT_PREFIX))
	assert_gt(painted, 0, "la carrosserie se teinte toujours")


func test_merged_pieces_keep_the_model_bounds() -> void:
	var bounds: AABB = ModelCache.bounds(CAR)
	var merged: AABB = AABB()
	var first: bool = true
	for piece: ModelCache.Piece in ModelCache.pieces(CAR):
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		merged = box if first else merged.merge(box)
		first = false
	assert_true(merged.position.is_equal_approx(bounds.position) and merged.size.is_equal_approx(bounds.size))
