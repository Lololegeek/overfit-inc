class_name VrGlass
extends Node
## Écran net du casque autonome. L'image du jeu y est plus petite que les
## dalles et floutée sur les bords : un texte n'y survit pas. Ici, c'est le
## casque lui-même qui affiche l'écran, au pixel près, derrière l'image du jeu ;
## `VrScreen` y découpe une fenêtre, et les mains passent donc bien devant.
## Sans casque capable, rien ne change : l'écran se dessine dans la scène.

## Le nom, pas la classe : la version web du moteur n'a pas OpenXR.
const LAYER: StringName = &"OpenXRCompositionLayerQuad"
## Opacité à partir de laquelle un pixel est confié au casque. En dessous
## (voile du menu pause, ombres), la scène reste visible au travers.
const SOLID: float = 0.6
## Images à attendre avant de découper : le casque n'a encore rien à montrer.
const WARM_UP: int = 3
## OpenXRInterface.SESSION_STATE_VISIBLE et SESSION_STATE_FOCUSED : le casque est
## sur la tête et affiche le jeu. Avant, lui confier une image échoue.
const VISIBLE_STATES: Array[int] = [4, 5]
## Images affichées avant de s'en servir : la première position doit être connue.
const SETTLE: int = 10

const COPY: String = """
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform float solid = 0.6;
void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	float kept = step(solid, seen.a);
	COLOR = vec4(mix(vec3(0.03, 0.025, 0.07), seen.rgb, seen.a) * kept, kept);
}
"""

var _screen: VrScreen
var _layer: Node3D
## Copie pleine résolution que le casque vient lire.
var _relay: SubViewport = SubViewport.new()
var _frames: int = 0
var _settled: int = 0


## `order` : du plus loin (-2) au plus proche (-1), toujours sous l'image du jeu.
static func create(rig: VrRig, screen: VrScreen, order: int) -> VrGlass:
	var glass: VrGlass = VrGlass.new()
	glass.name = "Glass"
	glass._screen = screen
	glass._copy(screen.viewport)
	glass._layer = ClassDB.instantiate(LAYER) as Node3D
	glass._layer.visible = false
	glass._layer.set(&"layer_viewport", glass._relay)
	glass._layer.set(&"sort_order", order)
	glass._layer.set(&"alpha_blend", true)
	# Options du plugin Meta, ignorées ailleurs : lissage et netteté au mieux.
	glass._layer.set(&"XR_FB_composition_layer_settings/manual/supersampling_mode", 2)
	glass._layer.set(&"XR_FB_composition_layer_settings/manual/sharpening_mode", 2)
	rig.add_child(glass._layer)
	return glass


## Vrai si ce moteur sait confier un écran au casque.
static func is_possible() -> bool:
	return ClassDB.class_exists(LAYER) and ClassDB.can_instantiate(LAYER)


func _exit_tree() -> void:
	_screen.set_cut_out(false)


## À appeler une fois par image, l'écran étant déjà à sa place.
func advance() -> void:
	_settled = _settled + 1 if _headset_shows() else 0
	var wanted: bool = _settled > SETTLE and _screen.is_visible_in_tree() and _screen.is_solid() \
			and bool(_layer.call(&"is_natively_supported"))
	_frames = _frames + 1 if wanted else 0
	_relay.render_target_update_mode = SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
	if wanted:
		_layer.global_transform = _screen.global_transform.orthonormalized()
		_layer.set(&"quad_size", _screen.size() * _screen.global_basis.x.length())
	_layer.visible = wanted
	_screen.set_cut_out(_frames > WARM_UP, SOLID)


static func _headset_shows() -> bool:
	var headset: XRInterface = XRServer.find_interface("OpenXR")
	return headset != null and headset.is_initialized() and int(headset.call(&"get_session_state")) in VISIBLE_STATES


func _copy(source: SubViewport) -> void:
	_relay.name = "Relay"
	_relay.size = source.size
	_relay.transparent_bg = true
	_relay.disable_3d = true
	_relay.gui_disable_input = true
	_relay.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_relay)
	var shader: Shader = Shader.new()
	shader.code = COPY
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"solid", SOLID)
	var picture: TextureRect = TextureRect.new()
	picture.texture = source.get_texture()
	picture.material = material
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(source.size)
	_relay.add_child(picture)
