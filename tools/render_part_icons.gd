extends Node3D
## Vignettes des composants de Monte-Tout : photographie chaque modèle vendu
## (assets/models/parts, robots, workshop) dans assets/images/parts/. À relancer
## quand un modèle change :
##   godot --path . tools/render_part_icons.tscn

const SIDE: int = 192
const OUT: String = "res://assets/images/parts/%s.png"


func _ready() -> void:
	var data: GameData = GameData.load_all()
	var models: Array[String] = []
	for part: ComponentDef in data.workshop.components:
		if not part.model.is_empty() and not models.has(part.model):
			models.append(part.model)
	models.append("workshop/screw")
	for gpu: GpuSpec in data.gpus.all():
		if not models.has(data.workshop.gpu_model(gpu)):
			models.append(data.workshop.gpu_model(gpu))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/images/parts"))
	var viewport: SubViewport = _studio()
	var camera: Camera3D = viewport.get_node("Camera") as Camera3D
	for model: String in models:
		var node: Node3D = PartModel.create(model, Color(0.86, 0.87, 0.9))
		viewport.add_child(node)
		var box: AABB = PartModel.bounds(model)
		var flat: bool = box.size.y < maxf(box.size.x, box.size.z) * 0.35
		var direction: Vector3 = Vector3(0.45, 1.1 if flat else 0.55, 0.85).normalized()
		camera.position = box.get_center() + direction * box.size.length() * 2.15
		camera.look_at(box.get_center())
		for i: int in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image: Image = viewport.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.save_png(OUT % model.get_file())
		viewport.remove_child(node)
		node.queue_free()
	get_tree().quit()


func _studio() -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SIDE, SIDE)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_8X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_CLEAR_COLOR
	var sky: Sky = Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	world.environment.sky = sky
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment.ambient_light_energy = 0.9
	viewport.add_child(world)
	for setup: Array in [[Vector3(-45, 30, 0), 1.6], [Vector3(-20, -140, 0), 0.8]]:
		var light: DirectionalLight3D = DirectionalLight3D.new()
		light.rotation_degrees = setup[0]
		light.light_energy = setup[1]
		viewport.add_child(light)
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 28
	camera.near = 0.005
	viewport.add_child(camera)
	return viewport
