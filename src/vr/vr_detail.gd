class_name VrDetail
extends RefCounted
## Allège une zone pour le processeur graphique du casque : un objet disparaît
## quand il n'occupe plus qu'un petit angle du regard. Un vélo tient jusqu'au
## bout du trottoir, une poignée de porte s'efface de l'autre côté de la rue.

## Distance de coupure, en nombre de fois la taille de l'objet.
const RATIO: float = 34.0
const NEAREST: float = 7.0
## Au-delà de cette taille (façades, sol, immeubles), on ne coupe rien.
const LARGE: float = 7.0
const MARGIN: float = 1.5
## Les rangées de façade passent plus tôt à leur version lointaine, et les
## intérieurs des boutiques s'effacent plus tôt derrière leurs vitrines.
const SWITCH_SCALE: float = 0.6
const SWITCHES_UNDER: float = 60.0


static func lighten(zone: Node) -> int:
	var touched: int = 0
	for node: Node in zone.find_children("*", "GeometryInstance3D", true, false):
		if _limit(node as GeometryInstance3D):
			touched += 1
	return touched


static func _limit(item: GeometryInstance3D) -> bool:
	# Un groupe d'objets répétés a une seule boîte : sa taille ne dit rien.
	if item is MultiMeshInstance3D:
		return _switch_sooner(item)
	if item is GPUParticles3D or item is CPUParticles3D:
		return false
	var size: float = (item.get_aabb().size * item.global_basis.get_scale()).length()
	if size <= 0.0 or size > LARGE:
		return false
	var limit: float = maxf(NEAREST, size * RATIO)
	if item.visibility_range_end > 0.0 and item.visibility_range_end <= limit:
		return false
	item.visibility_range_end = limit
	item.visibility_range_end_margin = MARGIN
	return true


static func _switch_sooner(row: GeometryInstance3D) -> bool:
	if row.visibility_range_begin <= 0.0 and (row.visibility_range_end <= 0.0 or row.visibility_range_end > SWITCHES_UNDER):
		return false
	row.visibility_range_begin *= SWITCH_SCALE
	if row.visibility_range_end <= SWITCHES_UNDER:
		row.visibility_range_end *= SWITCH_SCALE
	return true
