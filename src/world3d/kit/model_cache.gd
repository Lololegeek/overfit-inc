class_name ModelCache
extends RefCounted
## Modèles glb des décors, chargés une fois et découpés en morceaux simples
## (maillage + position dans le modèle) : chaque copie posée réutilise les mêmes
## maillages, et une rangée de copies devient une MultiMesh par morceau.
## Un matériau dont le nom commence par « Paint » prend la teinte de la pose
## (carrosserie d'une voiture, store d'une boutique...).

const PAINT_PREFIX: String = "Paint"
const STUDIO_PAINT: String = "Paint_"
const NATURAL_FADE: float = 0.22
const NATURAL_DEPTH: float = 0.86
const GLOSS_METALLIC: float = 0.35
const POSTER_MATERIAL: String = "StreetPoster"
const POSTER_COLOR: Color = Color(0.07, 0.09, 0.2)
const GLOSS_ROUGHNESS: float = 0.24
## Les petits morceaux d'un modèle (moins de triangles que ça) sont fusionnés
## en un maillage par matériau : une voiture garée passait de 36 appels de
## dessin à quelques-uns. Les gros morceaux restent à part pour garder leurs
## niveaux de détail (arbres…).
const MERGE_MAX_TRIANGLES: int = 4000


## Un morceau d'un modèle : un maillage, sa place, et ses surfaces à teinter.
class Piece:
	var mesh: Mesh
	var transform: Transform3D
	var paint_surfaces: PackedInt32Array = []


static var _pieces: Dictionary[String, Array] = {}
static var _bounds: Dictionary[String, AABB] = {}
static var _painted: Dictionary[String, Material] = {}
static var _painted_meshes: Dictionary[String, Mesh] = {}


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
				# Modèles de l'atelier Blender : la matière partagée du jeu.
				var shared: StandardMaterial3D = PropMaterials.resolve(material)
				if shared != null:
					instance.mesh.surface_set_material(surface, shared)
					material = shared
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
	result = _merged(result)
	_pieces[path] = result
	_bounds[path] = bounds
	return result


## Fusionne les petits morceaux par matériau (et format de sommets).
static func _merged(pieces: Array) -> Array:
	if pieces.size() < 2:
		return pieces
	var kept: Array = []
	var groups: Dictionary[String, Array] = {}
	var order: Array[String] = []
	for piece: Piece in pieces:
		var mesh: ArrayMesh = piece.mesh as ArrayMesh
		if mesh == null or not piece.paint_surfaces.is_empty() or not _plain(mesh) or _triangles(mesh) > MERGE_MAX_TRIANGLES:
			kept.append(piece)
			continue
		for surface: int in mesh.get_surface_count():
			var material: Material = mesh.surface_get_material(surface)
			var key: String = "%d:%d" % [material.get_instance_id() if material != null else 0, mesh.surface_get_format(surface)]
			if not groups.has(key):
				var tool: SurfaceTool = SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[key] = [material, tool, 0]
				order.append(key)
			(groups[key][1] as SurfaceTool).append_from(mesh, surface, piece.transform)
			groups[key][2] = int(groups[key][2]) + 1
	var merged_count: int = 0
	for key: String in order:
		merged_count += int(groups[key][2])
	if merged_count < 2:
		return pieces
	if kept.size() + 1 >= pieces.size():
		return pieces
	var merged: ArrayMesh = ArrayMesh.new()
	var whole: Piece = Piece.new()
	whole.transform = Transform3D.IDENTITY
	for key: String in order:
		var material: Material = groups[key][0]
		(groups[key][1] as SurfaceTool).commit(merged)
		var index: int = merged.get_surface_count() - 1
		merged.surface_set_material(index, material)
	whole.mesh = merged
	kept.append(whole)
	return kept


## Morceau sans rien de particulier : pas de peinture (teinte par pose), pas de
## vitre de nuit ni d'affiche (shaders qui dépendent de la place du morceau),
## pas de transparence. Seuls ceux-là sont fusionnés.
static func _plain(mesh: ArrayMesh) -> bool:
	for surface: int in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		if material == null:
			continue
		var standard: BaseMaterial3D = material as BaseMaterial3D
		if standard == null or standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
		if material.resource_name.begins_with(PAINT_PREFIX) or material.resource_name == POSTER_MATERIAL:
			return false
	return true


static func _triangles(mesh: ArrayMesh) -> int:
	var total: int = 0
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		total += indices.size() / 3 if not indices.is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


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
	if standard != null and PropMaterials.is_glow(material):
		standard.albedo_color = tint * PropMaterials.GLOW_ENERGY
	elif standard != null:
		standard.albedo_color = natural(tint) if material.resource_name.begins_with(STUDIO_PAINT) else tint
		if gloss:
			# Carrosserie : peinture un peu métallisée sous un vernis net.
			standard.metallic = GLOSS_METALLIC
			standard.roughness = GLOSS_ROUGHNESS
			standard.clearcoat_enabled = true
			standard.clearcoat = 1.0
			standard.clearcoat_roughness = 0.06
	_painted[key] = copy
	return copy


## Copie du maillage aux surfaces peintes déjà teintées, partagée par couleur :
## une MultiMesh n'a pas de matériau par surface.
static func painted_mesh(piece: Piece, tint: Color, gloss: bool = false) -> Mesh:
	var key: String = "%d:%s:%s" % [piece.mesh.get_instance_id(), tint.to_html(), gloss]
	if not _painted_meshes.has(key):
		var copy: Mesh = piece.mesh.duplicate() as Mesh
		for surface: int in piece.paint_surfaces:
			copy.surface_set_material(surface, painted(piece.mesh.surface_get_material(surface), tint, gloss))
		_painted_meshes[key] = copy
	return _painted_meshes[key]


## Teinte d'un tissu, d'un cuir ou d'une peinture réels : les couleurs vives des
## données, faites pour des aplats, sont un peu désaturées et assombries.
static func natural(tint: Color) -> Color:
	var grey: float = tint.get_luminance()
	return tint.lerp(Color(grey, grey, grey, tint.a), NATURAL_FADE) * Color(NATURAL_DEPTH, NATURAL_DEPTH, NATURAL_DEPTH)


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
