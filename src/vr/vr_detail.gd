class_name VrDetail
extends RefCounted
## Allège une zone pour le processeur graphique du casque : un objet disparaît
## quand il n'occupe plus qu'un petit angle du regard. Un vélo tient jusqu'au
## bout du trottoir, une poignée de porte s'efface de l'autre côté de la rue.

## Distance de coupure, en nombre de fois la taille de l'objet.
const RATIO: float = 34.0
const NEAREST: float = 7.0
## Un ordinateur garde les petits objets bien plus loin.
const TETHERED: float = 2.5
## Au-delà de cette taille (façades, sol, immeubles), on ne coupe rien.
const LARGE: float = 7.0
const MARGIN: float = 1.5
## Les rangées de façade passent plus tôt à leur version lointaine, et les
## intérieurs des boutiques s'effacent plus tôt derrière leurs vitrines.
const SWITCH_SCALE: float = 0.6
const SWITCHES_UNDER: float = 60.0
## Au volant, tout défile : les distances raccourcissent encore, et surtout
## celles des intérieurs des boutiques, qu'on n'aperçoit qu'en passant devant.
const DRIVING_SCALE: float = 0.6
const DRIVING_INSIDE: float = 0.55
const DRIVING_UNDER: float = 100.0
const INTERIOR: StringName = &"Interior"
const ON_FOOT_META: StringName = &"on_foot_range"


static func lighten(zone: Node) -> int:
	var touched: int = 0
	for node: Node in zone.find_children("*", "GeometryInstance3D", true, false):
		if _limit(node as GeometryInstance3D):
			touched += 1
	return touched


## Allège encore la zone tant qu'on conduit, puis remet les distances à pied.
static func set_driving(zone: Node, driving: bool) -> void:
	if VrMode.tethered:
		return
	var inside: Array[Node] = []
	for interior: Node in zone.find_children(INTERIOR, "Node3D", true, false):
		inside.append_array(interior.find_children("*", "GeometryInstance3D", true, false))
	var hidden: Dictionary[Node, bool] = {}
	for node: Node in inside:
		hidden[node] = true
	for node: Node in zone.find_children("*", "GeometryInstance3D", true, false):
		var item: GeometryInstance3D = node as GeometryInstance3D
		if not driving:
			if item.has_meta(ON_FOOT_META):
				var before: Vector2 = item.get_meta(ON_FOOT_META)
				item.visibility_range_begin = before.x
				item.visibility_range_end = before.y
				item.remove_meta(ON_FOOT_META)
			continue
		if item.has_meta(ON_FOOT_META) or (item.visibility_range_end <= 0.0 and item.visibility_range_begin <= 0.0):
			continue
		var factor: float = DRIVING_INSIDE if hidden.has(item) else DRIVING_SCALE
		item.set_meta(ON_FOOT_META, Vector2(item.visibility_range_begin, item.visibility_range_end))
		# Une version de près et sa version lointaine se relaient au même endroit.
		item.visibility_range_begin *= factor
		if item.visibility_range_end <= DRIVING_UNDER:
			item.visibility_range_end *= factor


static func _limit(item: GeometryInstance3D) -> bool:
	# Un groupe d'objets répétés a une seule boîte : sa taille ne dit rien.
	if item is MultiMeshInstance3D:
		return _switch_sooner(item)
	if item is GPUParticles3D or item is CPUParticles3D:
		return false
	var size: float = (item.get_aabb().size * item.global_basis.get_scale()).length()
	if size <= 0.0 or size > LARGE:
		return false
	var limit: float = maxf(NEAREST, size * RATIO) * (TETHERED if VrMode.tethered else 1.0)
	if item.visibility_range_end > 0.0 and item.visibility_range_end <= limit:
		return false
	item.visibility_range_end = limit
	item.visibility_range_end_margin = MARGIN
	return true


static func _switch_sooner(row: GeometryInstance3D) -> bool:
	if VrMode.tethered:
		return false
	if row.visibility_range_begin <= 0.0 and (row.visibility_range_end <= 0.0 or row.visibility_range_end > SWITCHES_UNDER):
		return false
	row.visibility_range_begin *= SWITCH_SCALE
	if row.visibility_range_end <= SWITCHES_UNDER:
		row.visibility_range_end *= SWITCH_SCALE
	return true
