extends GutTest
## Boîte chanfreinée des décors en pièces simples.


func test_rounded_box_keeps_the_size_and_faces_outward() -> void:
	var size: Vector3 = Vector3(0.8, 1.6, 0.6)
	var mesh: ArrayMesh = RoundedBox.build(size, 0.04)
	assert_true(mesh.get_aabb().size.is_equal_approx(size), "même encombrement qu'une boîte")
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	assert_eq(vertices.size(), 44 * 3, "44 triangles")
	for i: int in range(0, vertices.size(), 3):
		var center: Vector3 = (vertices[i] + vertices[i + 1] + vertices[i + 2]) / 3.0
		assert_gt(normals[i].dot(center), 0.0, "normale vers l'extérieur")
		var winding: Vector3 = (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i])
		assert_lt(winding.dot(normals[i]), 0.0, "sens horaire vu de dehors (face avant pour Godot)")


func test_props_use_beveled_boxes_but_not_for_thin_parts() -> void:
	assert_true(MeshCache.part(&"box", Vector3(0.6, 0.8, 0.5)) is ArrayMesh)
	assert_true(MeshCache.part(&"box", Vector3(0.6, 0.01, 0.5)) is BoxMesh, "trop fin pour un biseau")
	assert_true(MeshCache.part(&"cylinder", Vector3(0.3, 0.8, 0.3)) is CylinderMesh)
