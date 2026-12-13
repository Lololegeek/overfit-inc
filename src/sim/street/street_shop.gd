class_name StreetShop
extends RefCounted
## Boutique bancale de la rue : son enseigne, ses répliques d'accueil et ses
## articles.

var id: StringName
var name: String
var sign_text: String
var color: Color
var greetings: PackedStringArray
var items: Array[StreetItem] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> StreetShop:
	var shop: StreetShop = StreetShop.new()
	shop.id = StringName(reader.read_string(data, "id", context))
	shop.name = reader.read_string(data, "name", context)
	shop.sign_text = reader.read_string(data, "sign", context)
	shop.color = Color.from_string(reader.read_string(data, "color", context), Color.WHITE)
	shop.greetings = reader.read_string_list(data, "greetings", context)
	for record: Dictionary in reader.read_records(data, "items", context):
		shop.items.append(StreetItem.from_dict(record, "%s.%s" % [context, shop.id], reader))
	if shop.items.is_empty():
		reader.add_error(context, "la boutique « %s » n'a rien à vendre" % shop.id)
	return shop


func find_item(item_id: StringName) -> StreetItem:
	for item: StreetItem in items:
		if item.id == item_id:
			return item
	return null
