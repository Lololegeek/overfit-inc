class_name BuildingDef
extends RefCounted
## Bâtiment de la rue (data/street.json). Sa façade (et sa porte) regarde vers
## +z de son repère ; `rot` le tourne vers la route.
## Sortes : garage (chez soi), site (un lieu achetable), shop (une boutique
## bancale), decor (un immeuble pour faire joli), squat (un immeuble abandonné,
## fenêtres condamnées, où l'on entre à pied).

const KINDS: Array[StringName] = [&"garage", &"site", &"shop", &"decor", &"squat"]

var id: StringName
var kind: StringName
## Lieu ou boutique liés au bâtiment.
var ref: StringName
var position: Vector3
var size: Vector3
var rotation_y: float
var color: Color
var accent: Color
var sign_text: String
## Revêtement des murs (SurfaceLibrary) : briques, enduit, béton...
var facade: StringName = &"plaster"
## Façade montée en modules du kit d'immeuble (fenêtres à encadrements,
## bandeaux, corniche) au lieu de murs simples percés.
var kit: bool = false
## Mobilier d'une boutique, en plus du comptoir : x depuis l'axe, z depuis
## le mur du fond (vers la vitrine).
var interior: Array[Placement] = []
## Revêtements de l'intérieur d'une boutique (sol, murs, soubassement).
var inside: InteriorStyle = InteriorStyle.new()
## Devanture d'une boutique : style, peinture, enseigne en relief, drapeaux.
var front: ShopFrontStyle = ShopFrontStyle.new()
## Inscriptions peintes sur les murs (graffitis), dans le repère du bâtiment.
var tags: Array[SignDef] = []
## Personnages à l'intérieur (vendeur, clients), dans le même repère que `interior`.
var people: Array[PersonDef] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> BuildingDef:
	var building: BuildingDef = BuildingDef.new()
	building.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, building.id]
	building.kind = StringName(reader.read_string(data, "kind", own))
	if not KINDS.has(building.kind):
		reader.add_error(own, "sorte de bâtiment inconnue « %s »" % building.kind)
	building.ref = StringName(reader.read_optional_string(data, "ref", own))
	if (building.kind == &"site" or building.kind == &"shop") and building.ref.is_empty():
		reader.add_error(own, "un lieu ou une boutique a besoin de « ref »")
	building.position = KitReader.vec3(data, "pos", own, reader)
	building.size = KitReader.vec3(data, "size", own, reader, Vector3(8, 6, 8))
	building.rotation_y = reader.read_optional_float(data, "rot", own, 0.0, -360.0, 360.0)
	building.color = KitReader.color(data, "color", own, reader, Color(0.7, 0.68, 0.62))
	building.accent = KitReader.color(data, "accent", own, reader, Color(0.9, 0.5, 0.2))
	building.sign_text = reader.read_optional_string(data, "sign", own)
	var facade: String = reader.read_optional_string(data, "facade", own)
	if not facade.is_empty():
		building.facade = StringName(facade)
	building.kit = reader.read_optional_bool(data, "kit", own, false)
	if data.has("interior"):
		for record: Dictionary in reader.read_records(data, "interior", own):
			building.interior.append(Placement.from_dict(record, "%s.interior" % own, reader, null))
	building.inside = InteriorStyle.from_dict(data, own, reader)
	building.front = ShopFrontStyle.from_dict(data, own, reader)
	if data.has("tags"):
		for record: Dictionary in reader.read_records(data, "tags", own):
			building.tags.append(SignDef.from_dict(record, "%s.tags" % own, reader))
	building.people = PersonDef.read_list(data, own, reader)
	if building.kit and building.kind == &"garage":
		reader.add_error(own, "le garage garde son rideau métallique, pas de façade en kit")
	if not SurfaceLibrary.has(building.facade):
		reader.add_error(own, "revêtement de façade inconnu « %s »" % building.facade)
	return building


## Tous les décors cités par le bâtiment : mobilier, comptoir et devanture.
func prop_ids() -> Array[StringName]:
	var result: Array[StringName] = [inside.counter]
	for placement: Placement in interior + front.items:
		result.append(placement.prop_id)
	if not front.sign_prop.is_empty():
		result.append(front.sign_prop)
	for module: StringName in [&"fk_shopfront", &"fk_shopdoor"]:
		if not front.style.is_empty():
			result.append(front.module(module))
	return result


## Teinte légère des murs : la couleur du bâtiment, adoucie pour garder la
## matière de la texture.
func wall_tint() -> Color:
	return Color.WHITE.lerp(color, 0.3)


## Point devant la porte, côté rue, dans le repère du monde de la rue.
func door_front() -> Vector3:
	return position + Basis(Vector3.UP, deg_to_rad(rotation_y)) * Vector3(0.0, 0.0, size.z * 0.5 + 1.4)
