class_name ModelCache
extends RefCounted
## Modèles glb des décors, chargés une fois et découpés en morceaux simples
## (maillage + position dans le modèle) : chaque copie posée réutilise les mêmes
## maillages, et une rangée de copies devient une MultiMesh par morceau.
## Un matériau dont le nom commence par « Paint » prend la teinte de la pose
## (carrosserie d'une voiture, store d'une boutique...).

const PAINT_PREFIX: String = "Paint"
const GLOSS_METALLIC: float = 0.35
const POSTER_MATERIAL: String = "StreetPoster"
const POSTER_COLOR: Color = Color(0.07, 0.09, 0.2)
const GLOSS_ROUGHNESS: float = 0.24


## Un morceau d'un modèle : un maillage, sa place, et ses surfaces à teinter.
class Piece:
	var mesh: Mesh
	var transform: Transform3D
	var paint_surfaces: PackedInt32Array = []


static var _pieces: Dictionary[String, Array] = {}
static var _bounds: Dictionary[String, AABB] = {}
static var _painted: Dictionary[String, Material] = {}


static func exists(path: String) -> bool:
	return ResourceLoader.exists(path)


## Morceaux du modèle (vide si le fichier manque).
static func pieces(path: String) -> Array:
	if _pieces.has(path):
		return _pieces[path]
	var result: Array = []
	var bounds: AABB = AABB()
	var scene: PackedScene = load(path) as PackedScene if exists(path) else null
	if scene != null:
		var root: Node = scene.instantiate()
		var first: bool = true
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			var instance: MeshInstance3D = node as MeshInstance3D
			if instance.mesh == null:
				continue
			var piece: Piece = Piece.new()
			piece.mesh = instance.mesh
			piece.transform = _relative_transform(instance, root)
			for surface: int in instance.mesh.get_surface_count():
				var material: Material = instance.mesh.surface_get_material(surface)
				_prepare_cutout(material)
				# Vitres de fenêtres : reflet du ciel le jour, allumées la nuit.
				if NightGlass.is_model_glass(material):
					instance.mesh.surface_set_material(surface, NightGlass.material())
				# Affiches publicitaires : un fond sombre, pour que leur texte se lise.
				elif material != null and material.resource_name == POSTER_MATERIAL:
					instance.mesh.surface_set_material(surface, _poster_material())
				if material != null and material.resource_name.begins_with(PAINT_PREFIX):
					piece.paint_surfaces.append(surface)
			result.append(piece)
			var box: AABB = piece.transform * instance.mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
		root.free()
	_pieces[path] = result
	_bounds[path] = bounds
	return result


## Boîte englobante du modèle entier, dans son repère.
static func bounds(path: String) -> AABB:
	pieces(path)
	return _bounds.get(path, AABB())


## Matériau « peint » d'une surface, teinté et partagé entre les copies de même couleur.
static func painted(material: Material, tint: Color, gloss: bool = false) -> Material:
	var key: String = "%d:%s:%s" % [material.get_instance_id(), tint.to_html(), gloss]
	if _painted.has(key):
		return _painted[key]
	var copy: Material = material.duplicate()
	var standard: BaseMaterial3D = copy as BaseMaterial3D
	if standard != null:
		standard.albedo_color = tint
		if gloss:
			# Carrosserie : peinture un peu métallisée sous un vernis net.
			standard.metallic = GLOSS_METALLIC
			standard.roughness = GLOSS_ROUGHNESS
			standard.clearcoat_enabled = true
			standard.clearcoat = 1.0
			standard.clearcoat_roughness = 0.06
	_painted[key] = copy
	return copy


static func _poster_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = POSTER_COLOR
	mat.roughness = 0.6
	mat.emission_enabled = true
	mat.emission = POSTER_COLOR
	mat.emission_energy_multiplier = 0.6
	return mat


static func _relative_transform(node: Node3D, root: Node) -> Transform3D:
	var result: Transform3D = node.transform
	var parent: Node = node.get_parent()
	while parent != null and parent != root:
		if parent is Node3D:
			result = (parent as Node3D).transform * result
		parent = parent.get_parent()
	return result


## Feuillage et grillages : une texture à trous en transparence mélangée trie
## mal et coûte cher. Ils passent en découpe alpha, visibles des deux côtés.
## Les vitres (transparentes sans texture) restent en transparence.
static func _prepare_cutout(material: Material) -> void:
	var standard: BaseMaterial3D = material as BaseMaterial3D
	if standard == null or standard.albedo_texture == null:
		return
	if standard.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		return
	standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	standard.alpha_scissor_threshold = 0.5
	standard.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	standard.cull_mode = BaseMaterial3D.CULL_DISABLED
