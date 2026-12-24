class_name InfillShopDef
extends RefCounted
## Petit commerce fermé d'un immeuble mitoyen (street.json, « infill_shops ») :
## son nom sur le bandeau, le style de sa devanture et ce qu'il a en vitrine.

const STYLES: Array[StringName] = [&"wood", &"metal"]

var title: String
var style: StringName
var paint: Color
## Décor posé derrière la vitre.
var display: StringName
var has_awning: bool


static func from_dict(data: Dictionary, context: String, reader: DataReader, props: PropCatalog) -> InfillShopDef:
	var shop: InfillShopDef = InfillShopDef.new()
	shop.title = reader.read_string(data, "name", context)
	var own: String = "%s.%s" % [context, shop.title]
	shop.style = StringName(reader.read_string(data, "style", own))
	if not STYLES.has(shop.style):
		reader.add_error(own, "style de devanture inconnu « %s »" % shop.style)
		shop.style = STYLES[0]
	shop.paint = KitReader.color(data, "paint", own, reader, Color(0.2, 0.2, 0.24))
	shop.display = StringName(reader.read_string(data, "display", own))
	if props != null and props.find(shop.display) == null:
		reader.add_error(own, "décor inconnu « %s »" % shop.display)
	shop.has_awning = reader.read_optional_bool(data, "awning", own, false)
	return shop
