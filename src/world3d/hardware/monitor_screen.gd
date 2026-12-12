class_name MonitorScreen
extends Node3D
## Affiche une image sur la dalle d'un modèle d'écran : remplace le matériau de
## la surface de dalle par un matériau émissif construit à partir de `screen_texture`.

const SCREEN_MATERIAL_PREFIX: String = "Screen_"

@export var screen_texture: Texture2D
@export_range(0.0, 4.0) var brightness: float = 1.4


func _ready() -> void:
	if screen_texture == null:
		return
	var mesh_instance: MeshInstance3D = _find_mesh(self)
	if mesh_instance == null:
		push_error("MonitorScreen : aucun MeshInstance3D sous %s" % name)
		return
	var surface: int = _screen_surface(mesh_instance.mesh)
	if surface < 0:
		push_error("MonitorScreen : pas de surface %s* dans %s" % [SCREEN_MATERIAL_PREFIX, name])
		return
	mesh_instance.set_surface_override_material(surface, _build_material())


func _build_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = screen_texture
	material.emission_enabled = true
	material.emission_texture = screen_texture
	material.emission_energy_multiplier = brightness
	material.roughness = 0.15
	return material


func _screen_surface(mesh: Mesh) -> int:
	for surface: int in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		if material != null and material.resource_name.begins_with(SCREEN_MATERIAL_PREFIX):
			return surface
	return -1


func _find_mesh(node: Node) -> MeshInstance3D:
	for child: Node in node.get_children():
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance != null:
			return mesh_instance
		var nested: MeshInstance3D = _find_mesh(child)
		if nested != null:
			return nested
	return null
