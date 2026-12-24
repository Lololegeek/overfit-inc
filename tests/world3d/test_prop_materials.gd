extends GutTest
## Matières partagées des modèles de l'atelier Blender (`PropMaterials`).


func _named(material_name: String) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.resource_name = material_name
	return material


func test_every_kind_has_its_textures() -> void:
	for kind: String in PropMaterials.KINDS:
		var real: StandardMaterial3D = PropMaterials.resolve(_named("OF_%s" % kind))
		assert_not_null(real, kind)
		var wanted: Dictionary = PropMaterials.KINDS[kind]
		assert_eq(real.albedo_texture != null, wanted.has("color"), "%s : couleur" % kind)
		assert_eq(real.normal_texture != null, wanted.has("normal"), "%s : relief" % kind)


func test_materials_are_shared() -> void:
	assert_same(PropMaterials.resolve(_named("OF_oak")), PropMaterials.resolve(_named("OF_oak")))
	assert_ne(PropMaterials.resolve(_named("OF_oak")), PropMaterials.resolve(_named("Paint_oak")))


func test_other_materials_are_left_alone() -> void:
	assert_null(PropMaterials.resolve(null))
	assert_null(PropMaterials.resolve(_named("FacadeWindowGlass")))
	assert_null(PropMaterials.resolve(_named("OF_inconnu")))


## Chaque matière nommée dans un modèle de l'atelier existe vraiment.
func test_studio_models_only_use_known_materials() -> void:
	for folder: String in ["props", "parts", "hardware"]:
		var path: String = "res://assets/models/%s" % folder
		for file: String in DirAccess.get_files_at(path):
			if not file.ends_with(".glb.import"):
				continue
			var root: Node = (load(path.path_join(file.trim_suffix(".import"))) as PackedScene).instantiate()
			for node: Node in root.find_children("*", "MeshInstance3D", true, false):
				var mesh: Mesh = (node as MeshInstance3D).mesh
				for surface: int in mesh.get_surface_count():
					var material: Material = mesh.surface_get_material(surface)
					if material != null and material.resource_name.begins_with("OF_"):
						assert_not_null(PropMaterials.resolve(material), "%s : %s" % [file, material.resource_name])
			root.free()


func test_the_garage_is_dressed() -> void:
	var garage: Node3D = (load("res://src/world3d/rooms/garage.tscn") as PackedScene).instantiate()
	add_child_autofree(garage)
	var plain: Array[String] = []
	for node: Node in garage.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in (mesh.get_surface_count() if mesh != null else 0):
			var material: Material = mesh.surface_get_material(surface)
			if PropMaterials.resolve(material) != null and PropMaterials.resolve(material) != material:
				plain.append("%s:%s" % [node.name, material.resource_name])
	assert_eq(plain, [] as Array[String], "toutes les matières de l'atelier sont posées")
