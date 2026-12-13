class_name StreetSettings
extends RefCounted
## Les boutiques bancales de la rue (data/street_shops.json).

const DEFAULT_PATH: String = "res://data/street_shops.json"
const ROOT_KEY: String = "street_shops"

var shops: Array[StreetShop] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> StreetSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> StreetSettings:
	var settings: StreetSettings = StreetSettings.new()
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "shops", context):
		var shop: StreetShop = StreetShop.from_dict(record, "%s.shops" % context, reader)
		if ids.has(shop.id):
			reader.add_error(context, "boutique en double « %s »" % shop.id)
		ids[shop.id] = true
		settings.shops.append(shop)
	return settings


func find_shop(id: StringName) -> StreetShop:
	for shop: StreetShop in shops:
		if shop.id == id:
			return shop
	return null
