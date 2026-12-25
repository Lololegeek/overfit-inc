class_name CarMirror
extends Node3D
## Rétroviseur intérieur qui marche : une petite caméra à la lunette arrière,
## dessinée une image sur trois. Réservé à l'ordinateur.

const SIZE: Vector2i = Vector2i(400, 100)
const GLASS: Vector2 = Vector2(0.196, 0.047)
const GLASS_AT: Vector3 = Vector3(0.0, 1.235, 0.2455)
const CAMERA_AT: Vector3 = Vector3(0.0, 1.22, -1.95)
const FOV: float = 19.0
const EVERY: int = 3
const FAR: float = 130.0

var enabled: bool = false: set = _set_enabled
var _view: SubViewport = SubViewport.new()
var _eye: Camera3D = Camera3D.new()
var _frame: int = 0


static func is_supported() -> bool:
	return not (VrMode.active or OS.has_feature("mobile") or OS.has_feature("web"))


func _init() -> void:
	name = "Mirror"
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	_eye.fov = FOV
	_eye.far = FAR
	_view.add_child(_eye)
	add_child(_view)
	var glass: MeshInstance3D = MeshInstance3D.new()
	glass.name = "Glass"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = GLASS
	glass.mesh = quad
	glass.position = GLASS_AT
	glass.rotation.y = PI
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _view.get_texture()
	# Une image de rétroviseur est retournée de gauche à droite.
	material.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	material.uv1_offset = Vector3(1.0, 0.0, 0.0)
	glass.material_override = material
	add_child(glass)


func _process(_delta: float) -> void:
	if not enabled:
		return
	_eye.global_transform = global_transform * Transform3D(Basis.IDENTITY, CAMERA_AT)
	_frame += 1
	if _frame % EVERY == 0:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Même ciel et même lumière que la scène, sans les effets coûteux.
func _set_enabled(value: bool) -> void:
	enabled = value
	if not value or not is_inside_tree():
		return
	var scene: Environment = get_world_3d().environment
	if scene == null:
		return
	var light: Environment = scene.duplicate() as Environment
	light.ssao_enabled = false
	light.ssil_enabled = false
	light.sdfgi_enabled = false
	light.volumetric_fog_enabled = false
	light.glow_enabled = false
	_eye.environment = light
