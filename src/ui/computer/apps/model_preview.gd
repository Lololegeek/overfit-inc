class_name ModelPreview
extends SubViewportContainer
## Aperçu 3D qui tourne sur un plateau : le robot ou le gadget que l'on est en
## train de concevoir. Un petit monde à part (lumière, caméra), rendu dans une
## vignette ; le modèle n'est reconstruit que s'il change.

const TURN_SPEED: float = 0.6

var _viewport: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _key: String = ""


static func create(side: Vector2 = Vector2(260, 240)) -> ModelPreview:
	var preview: ModelPreview = ModelPreview.new()
	preview.name = "Preview3D"
	preview.stretch = true
	preview.custom_minimum_size = side
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview._build()
	return preview


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.72, 0.95)
	environment.ambient_light_energy = 0.75
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-40), deg_to_rad(35), 0)
	key.light_energy = 1.3
	_viewport.add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation = Vector3(deg_to_rad(-15), deg_to_rad(200), 0)
	rim.light_color = Color(0.7, 0.6, 1.0)
	rim.light_energy = 0.8
	_viewport.add_child(rim)
	var stand: MeshInstance3D = MeshInstance3D.new()
	stand.mesh = MeshCache.smooth(&"cylinder", Vector3(1.25, 0.06, 1.25))
	stand.position = Vector3(0, -0.03, 0)
	stand.material_override = MeshCache.material(Color(0.16, 0.13, 0.3), 0.15)
	_viewport.add_child(stand)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	_camera = Camera3D.new()
	_camera.fov = 32
	_viewport.add_child(_camera)
	_frame(1.0)


## Montre `model` (pas encore dans l'arbre), mis à l'échelle pour tenir dans
## le plateau : `height` est sa hauteur approximative en mètres. `key` évite
## de reconstruire le même modèle.
func show_model(key: String, model: Node3D, height: float) -> void:
	if key == _key:
		model.free()
		return
	_key = key
	for child: Node in _pivot.get_children():
		child.queue_free()
	var fit: float = 1.0 / maxf(height, 0.05)
	model.scale = Vector3.ONE * fit
	_pivot.add_child(model)
	_frame(1.0)


func _frame(height: float) -> void:
	# Hors de l'arbre, look_at ne marche pas : on construit la transformée.
	_camera.transform = Transform3D(Basis(), Vector3(0, height * 1.25, height * 3.1)).looking_at(
			Vector3(0, height * 0.42, 0), Vector3.UP)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_pivot.rotation.y += delta * TURN_SPEED
