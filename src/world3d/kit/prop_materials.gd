class_name PropMaterials
extends RefCounted
## Matériaux PBR partagés par tous les modèles de l'atelier Blender
## (art/blender/studio). Un modèle ne porte que des noms : « OF_oak », « OF_metal »,
## « Paint_fabric »... Le jeu met ici la vraie matière à la place, la même pour tous
## les décors : textures chargées une seule fois et pièces faciles à fusionner.
## La couleur d'une pièce vient de ses sommets ; les UV sont en mètres.

const ROOT: String = "res://assets/textures/props/%s.jpg"
const PREFIXES: Array[String] = ["OF_", "Paint_"]
const GLOW_ENERGY: float = 1.6

## Matière → texture de couleur, normale, rugosité, métal, taille d'une répétition (m).
const KINDS: Dictionary[String, Dictionary] = {
	"matte": {"color": "wear_color", "normal": "grain_normal", "rough": 0.9, "relief": 0.4, "tile": 0.5},
	"satin": {"color": "wear_color", "normal": "grain_normal", "rough": 0.55, "relief": 0.22, "tile": 0.35, "wear": true},
	"gloss": {"color": "wear_color", "rough": 0.24, "tile": 0.8, "wear": true, "clearcoat": true},
	"metal": {"color": "wear_color", "normal": "grain_normal", "rough": 0.42, "relief": 0.1, "metal": 0.85, "tile": 0.6, "wear": true},
	"chrome": {"rough": 0.2, "metal": 1.0, "tile": 0.6, "wear": true},
	"brass": {"color": "wear_color", "rough": 0.36, "metal": 0.95, "tile": 0.5, "wear": true},
	"oak": {"color": "oak_color", "normal": "oak_normal", "rough": 0.55, "tile": 0.9},
	"planks": {"color": "planks_color", "normal": "planks_normal", "rough": 0.85, "tile": 1.2},
	"fabric": {"color": "fabric_color", "normal": "fabric_normal", "rough": 0.95, "tile": 0.35},
	"leather": {"color": "leather_color", "normal": "leather_normal", "rough": 0.5, "tile": 0.45},
	# Garnitures de voiture : plastique grainé souple, cuir fin, ciel de toit.
	"vinyl": {"normal": "leather_normal", "rough": 0.72, "relief": 0.55, "tile": 0.16},
	"nappa": {"normal": "leather_normal", "rough": 0.46, "relief": 0.7, "tile": 0.22},
	"cloth": {"normal": "fabric_normal", "rough": 1.0, "relief": 0.6, "tile": 0.12},
	# Mains nues : UV propres (`hand_skin.py`), la rugosité est dans l'image.
	"skin": {"color": "skin_color", "normal": "skin_normal", "gloss": "skin_rough", "tile": 1.0},
	"piano": {"rough": 0.12, "tile": 1.0},
	"marble": {"color": "marble_color", "rough": 0.16, "tile": 1.1},
	"cardboard": {"color": "cardboard_color", "normal": "cardboard_normal", "rough": 0.92, "tile": 0.5},
	"concrete": {"color": "concrete_color", "normal": "concrete_normal", "rough": 0.9, "tile": 1.6},
	"rust": {"color": "rust_color", "normal": "rust_normal", "rough": 0.85, "metal": 0.25, "tile": 0.9},
	"rubber": {"color": "wear_color", "normal": "grain_normal", "rough": 0.88, "tile": 0.2},
	"leaf": {"rough": 0.55, "two_sided": true, "tile": 1.0},
	"glass": {"rough": 0.05, "alpha": 0.24, "tile": 1.0},
	"glass_blue": {"rough": 0.06, "alpha": 0.42, "tile": 1.0},
	"glass_dark": {"rough": 0.05, "alpha": 0.72, "tile": 1.0},
	"water": {"rough": 0.04, "alpha": 0.6, "tile": 1.0},
	"glow": {"glow": true, "tile": 1.0},
}

static var _materials: Dictionary[String, StandardMaterial3D] = {}


## Vraie matière d'un matériau de l'atelier, ou `null` si ce n'en est pas un.
static func resolve(material: Material) -> StandardMaterial3D:
	if material == null:
		return null
	var full_name: String = material.resource_name
	if _materials.has(full_name):
		return _materials[full_name]
	for prefix: String in PREFIXES:
		var kind: String = full_name.trim_prefix(prefix)
		if full_name.begins_with(prefix) and KINDS.has(kind):
			_materials[full_name] = _build(full_name, KINDS[kind])
			return _materials[full_name]
	return null


static func is_glow(material: Material) -> bool:
	return material != null and material.resource_name.ends_with("_glow")


## Pose les vraies matières sur toute une scène glb instanciée telle quelle
## (garage, baie) ; les décors du catalogue passent par ModelCache.
static func dress(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		for surface: int in mesh.get_surface_count():
			var real: StandardMaterial3D = resolve(mesh.surface_get_material(surface))
			if real != null:
				mesh.surface_set_material(surface, real)


static func _build(full_name: String, kind: Dictionary) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.resource_name = full_name
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var repeat: float = 1.0 / float(kind.get("tile", 1.0))
	mat.uv1_scale = Vector3(repeat, repeat, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind.get("glow", false):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(GLOW_ENERGY, GLOW_ENERGY, GLOW_ENERGY)
		return mat
	mat.roughness = kind.get("rough", 0.7)
	mat.metallic = kind.get("metal", 0.0)
	if kind.has("color"):
		mat.albedo_texture = _load(kind["color"])
	if kind.has("normal"):
		mat.normal_enabled = true
		mat.normal_texture = _load(kind["normal"])
		mat.normal_scale = kind.get("relief", 1.0)
	if kind.get("wear", false):
		# La carte d'usure vaut 0,72 en moyenne : on garde la rugosité voulue.
		mat.roughness_texture = _load("wear_rough")
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness = minf(1.0, mat.roughness / 0.72)
	if kind.has("gloss"):
		mat.roughness_texture = _load(kind["gloss"])
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness = 1.0
	if kind.get("clearcoat", false):
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.6
		mat.clearcoat_roughness = 0.08
	if kind.get("two_sided", false):
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind.has("alpha"):
		mat.albedo_color.a = kind["alpha"]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


static func _load(texture: String) -> Texture2D:
	return load(ROOT % texture) as Texture2D
