class_name SurfaceLibrary
extends RefCounted
## Matériaux PBR des grandes surfaces (route, trottoir, façades...) à partir des
## textures Poly Haven de assets/textures/surfaces/<texture>/ (couleur, normale,
## rugosité). Les textures sont plaquées en triplanaire dans le repère du monde :
## un bloc de n'importe quelle taille reçoit des briques à la bonne échelle, sans
## UV à calculer, et deux murs voisins se raccordent.
## Un matériau est partagé entre toutes les surfaces de même sorte et de même teinte.

const ROOT: String = "res://assets/textures/surfaces/%s/%s.jpg"

## Sorte de surface → texture et taille réelle d'une répétition (m).
const SURFACES: Dictionary[StringName, Dictionary] = {
	&"asphalt": {"texture": "asphalt_02", "tile": 5.0},
	&"pavement": {"texture": "concrete_pavement", "tile": 2.5},
	&"grass": {"texture": "sparse_grass", "tile": 4.0},
	&"gravel": {"texture": "gravel_floor_02", "tile": 3.0},
	&"plaza": {"texture": "precast_stone_paving", "tile": 2.6},
	&"red_brick": {"texture": "red_brick_03", "tile": 2.2},
	&"painted_brick": {"texture": "painted_brick", "tile": 2.4},
	&"white_brick": {"texture": "white_bricks", "tile": 2.2},
	&"dark_brick": {"texture": "dark_brick_wall", "tile": 2.4},
	&"plaster": {"texture": "white_plaster_02", "tile": 3.0},
	&"yellow_plaster": {"texture": "yellow_plaster", "tile": 3.0},
	&"concrete": {"texture": "concrete_wall_008", "tile": 3.5},
	&"facade_tiles": {"texture": "rectangular_facade_tiles", "tile": 2.0},
	&"corrugated": {"texture": "corrugated_iron_02", "tile": 2.5},
	&"shutter": {"texture": "painted_metal_shutter", "tile": 2.0},
	&"floor_tiles": {"texture": "large_floor_tiles_02", "tile": 2.4},
	&"laminate": {"texture": "laminate_floor_02", "tile": 2.0},
	&"worn_concrete": {"texture": "concrete_floor_worn_001", "tile": 3.0},
	&"painted_plaster": {"texture": "painted_plaster_wall", "tile": 3.0},
	&"subway_tiles": {"texture": "long_white_tiles", "tile": 1.27},
	&"wood_panels": {"texture": "dark_paneled_wood", "tile": 1.4},
	&"parquet": {"texture": "herringbone_parquet", "tile": 3.4},
	&"checker_tiles": {"texture": "interior_tiles", "tile": 1.9},
	&"old_wallpaper": {"texture": "decrepit_wallpaper", "tile": 2.5},
	&"dirty_concrete": {"texture": "dirty_concrete", "tile": 3.0},
}

static var _materials: Dictionary[String, StandardMaterial3D] = {}


static func has(kind: StringName) -> bool:
	return SURFACES.has(kind)


## Matériau d'une sorte de surface, teinté (blanc : couleurs d'origine).
static func material(kind: StringName, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = "%s:%s" % [kind, tint.to_html()]
	if _materials.has(key):
		return _materials[key]
	var surface: Dictionary = SURFACES.get(kind, {})
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 1.0
	if not surface.is_empty():
		var texture_id: String = surface["texture"]
		mat.albedo_texture = _load(texture_id, "diffuse")
		mat.normal_enabled = true
		mat.normal_texture = _load(texture_id, "normal")
		mat.roughness_texture = _load(texture_id, "roughness")
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_triplanar_sharpness = 4.0
		var repeat: float = 1.0 / float(surface["tile"])
		mat.uv1_scale = Vector3(repeat, repeat, repeat)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = mat
	return mat


## Matériau d'une sorte de surface teinté par la couleur des sommets : une
## seule surface pour des blocs de teintes différentes (voir BoxBatch).
static func vertex_tinted(kind: StringName) -> StandardMaterial3D:
	var key: String = "%s:vertex" % kind
	if _materials.has(key):
		return _materials[key]
	var mat: StandardMaterial3D = material(kind).duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	_materials[key] = mat
	return mat


static func _load(texture_id: String, map: String) -> Texture2D:
	var path: String = ROOT % [texture_id, map]
	if not ResourceLoader.exists(path):
		push_warning("Texture de surface absente : %s" % path)
		return null
	return load(path) as Texture2D
