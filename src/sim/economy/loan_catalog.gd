class_name LoanCatalog
extends RefCounted
## Catalogue des prêts disponibles à la banque (data/loans.json).

const DEFAULT_PATH: String = "res://data/loans.json"
const ROOT_KEY: String = "loans"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> LoanCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader) -> LoanCatalog:
	var catalog: LoanCatalog = LoanCatalog.new()
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var offer: LoanOffer = LoanOffer.from_dict(records[i], context, reader)
		catalog._index.add(offer.id, offer, context, reader)
	return catalog


func find(id: StringName) -> LoanOffer:
	return _index.find(id) as LoanOffer


func all() -> Array[LoanOffer]:
	var result: Array[LoanOffer] = []
	for item: RefCounted in _index.items():
		result.append(item as LoanOffer)
	return result


func size() -> int:
	return _index.size()
