class_name QuantizationCatalog
extends RefCounted
## Catalogue des formats de quantification.

const DEFAULT_PATH: String = "res://data/quantizations.json"
const ROOT_KEY: String = "quantizations"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> QuantizationCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader) -> QuantizationCatalog:
	var catalog: QuantizationCatalog = QuantizationCatalog.new()
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var quant: Quantization = Quantization.from_dict(records[i], context, reader)
		catalog._index.add(quant.id, quant, context, reader)
	return catalog


func find(id: StringName) -> Quantization:
	return _index.find(id) as Quantization


func all() -> Array[Quantization]:
	var result: Array[Quantization] = []
	for item: RefCounted in _index.items():
		result.append(item as Quantization)
	return result


func size() -> int:
	return _index.size()
