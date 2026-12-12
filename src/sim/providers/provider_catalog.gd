class_name ProviderCatalog
extends RefCounted
## Catalogue des hébergeurs et de leurs serveurs à louer (data/providers.json).

const DEFAULT_PATH: String = "res://data/providers.json"
const ROOT_KEY: String = "providers"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, gpus: GpuCatalog, path: String = DEFAULT_PATH) -> ProviderCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader, gpus)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader, gpus: GpuCatalog) -> ProviderCatalog:
	var catalog: ProviderCatalog = ProviderCatalog.new()
	var offer_ids: Dictionary[StringName, bool] = {}
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var provider: Provider = Provider.from_dict(records[i], context, reader, gpus)
		for offer: ServerOffer in provider.offers:
			if offer_ids.has(offer.id):
				reader.add_error(context, "offre en double « %s »" % offer.id)
			offer_ids[offer.id] = true
		catalog._index.add(provider.id, provider, context, reader)
	return catalog


func find(id: StringName) -> Provider:
	return _index.find(id) as Provider


func all() -> Array[Provider]:
	var result: Array[Provider] = []
	for item: RefCounted in _index.items():
		result.append(item as Provider)
	return result


func size() -> int:
	return _index.size()
