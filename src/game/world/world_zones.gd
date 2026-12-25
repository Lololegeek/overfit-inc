class_name WorldZones
extends Node3D
## Les zones du monde : le garage (déjà dans la scène), la rue et l'intérieur
## de chaque lieu. Elles sont posées très loin les unes des autres et une
## seule est visible à la fois, ce qui garde le téléphone au frais. La rue et
## les bureaux ne sont construits qu'à la première visite.

signal built(root: Node3D)

const GARAGE: StringName = &"garage"
const STREET: StringName = &"street"
const OFFICE_PREFIX: String = "office:"
const STREET_ORIGIN: Vector3 = Vector3(0.0, 0.0, 600.0)
const OFFICE_ORIGIN: Vector3 = Vector3(-300.0, 0.0, -600.0)
const OFFICE_SPACING: float = 90.0

var data: WorldData
var current: StringName = GARAGE
var _garage: Node3D
var _street: Node3D = null
var _offices: Dictionary[StringName, Node3D] = {}


func setup(world_data: WorldData, garage: Node3D) -> void:
	data = world_data
	_garage = garage


func garage() -> Node3D:
	return _garage


static func office_zone(site_id: StringName) -> StringName:
	return StringName(OFFICE_PREFIX + String(site_id))


## Lieu dont on visite l'intérieur (vide hors d'un bureau).
func current_site() -> StringName:
	var text: String = String(current)
	return StringName(text.trim_prefix(OFFICE_PREFIX)) if text.begins_with(OFFICE_PREFIX) else &""


func has_street() -> bool:
	return _street != null


func street() -> Node3D:
	if _street == null:
		_street = StreetBuilder.build(data.street, data.props, data.people)
		_street.position = STREET_ORIGIN
		_street.visible = current == STREET
		add_child(_street)
		built.emit(_street)
	return _street


func has_office(site_id: StringName) -> bool:
	return _offices.has(site_id)


## Intérieur d'un lieu, construit à la première visite (null si le lieu n'a
## pas d'intérieur dans les données).
func office(site_id: StringName, site_name: String) -> Node3D:
	if _offices.has(site_id):
		return _offices[site_id]
	var definition: OfficeDef = data.offices.find(site_id)
	if definition == null:
		return null
	var root: Node3D = OfficeBuilder.build(definition, site_name, data.props)
	root.position = office_origin(site_id)
	root.visible = current == office_zone(site_id)
	add_child(root)
	_offices[site_id] = root
	built.emit(root)
	return root


func office_origin(site_id: StringName) -> Vector3:
	var index: int = maxi(0, data.offices.site_ids().find(site_id))
	return OFFICE_ORIGIN + Vector3(OFFICE_SPACING * float(index), 0.0, 0.0)


func street_point(local: Vector3) -> Vector3:
	return STREET_ORIGIN + local


## Rend visible la zone demandée et cache toutes les autres.
func show_zone(zone: StringName) -> void:
	current = zone
	if _garage != null:
		_garage.visible = zone == GARAGE
	if _street != null:
		_street.visible = zone == STREET
	for site_id: StringName in _offices:
		_offices[site_id].visible = zone == office_zone(site_id)
