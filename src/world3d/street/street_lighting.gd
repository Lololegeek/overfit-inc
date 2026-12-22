class_name StreetLighting
extends Node3D
## Éclairage des lampadaires la nuit : un halo additif au sol sous chaque
## lampe (partout, même sur téléphone) et, avec le rendu avancé du PC, une
## vraie lumière par lampe. Le tout s'allume avec la nuit (NightGlass.amount).

const POOL_SHADER: Shader = preload("res://src/world3d/street/light_pool.gdshader")
const LAMP_PROP: StringName = &"lamp_post"
## Hauteur de l'ampoule au-dessus du pied du lampadaire.
const BULB_HEIGHT: float = 3.75
const POOL_SIZE: float = 9.0
const LIGHT_COLOR: Color = Color(1.0, 0.76, 0.48)
const LIGHT_ENERGY: float = 2.2
const LIGHT_RANGE: float = 11.0
const CHECK_EVERY: float = 0.5

var _lights: Array[OmniLight3D] = []
var _wait: float = 0.0
var _lit: bool = false


static func create(placements: Array[Placement], real_lights: bool) -> StreetLighting:
	var lighting: StreetLighting = StreetLighting.new()
	lighting.name = "StreetLighting"
	var spots: Array[Vector3] = lamp_spots(placements)
	var pool_material: ShaderMaterial = ShaderMaterial.new()
	pool_material.shader = POOL_SHADER
	var pool_mesh: PlaneMesh = PlaneMesh.new()
	pool_mesh.size = Vector2(POOL_SIZE, POOL_SIZE)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = pool_mesh
	multimesh.instance_count = spots.size()
	for index: int in spots.size():
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(spots[index].x, 0.06, spots[index].z)))
	var pools: MultiMeshInstance3D = MultiMeshInstance3D.new()
	pools.name = "Pools"
	pools.multimesh = multimesh
	pools.material_override = pool_material
	pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lighting.add_child(pools)
	if real_lights:
		for spot: Vector3 in spots:
			var light: OmniLight3D = OmniLight3D.new()
			light.light_color = LIGHT_COLOR
			light.light_energy = LIGHT_ENERGY
			light.omni_range = LIGHT_RANGE
			light.omni_attenuation = 1.4
			light.shadow_enabled = false
			light.position = spot + Vector3(0, BULB_HEIGHT, 0)
			light.visible = false
			lighting.add_child(light)
			lighting._lights.append(light)
	return lighting


## Pieds des lampadaires de la rue (répétitions comprises).
static func lamp_spots(placements: Array[Placement]) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for placement: Placement in placements:
		if placement.prop_id == LAMP_PROP:
			spots.append_array(placement.positions())
	return spots


func light_count() -> int:
	return _lights.size()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_EVERY
	var lit: bool = NightGlass.amount > 0.5
	if lit == _lit:
		return
	_lit = lit
	for light: OmniLight3D in _lights:
		light.visible = lit
