class_name ModelCatalog
extends RefCounted
## Catalogue de modèles (les open-weight disponibles dès le début de partie).

const DEFAULT_PATH: String = "res://data/open_weight_models.json"
const ROOT_KEY: String = "models"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> ModelCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader) -> ModelCatalog:
	var catalog: ModelCatalog = ModelCatalog.new()
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var model: ModelSpec = ModelSpec.from_dict(records[i], context, reader)
		catalog._index.add(model.id, model, context, reader)
	return catalog


func find(id: StringName) -> ModelSpec:
	return _index.find(id) as ModelSpec


func all() -> Array[ModelSpec]:
	var result: Array[ModelSpec] = []
	for item: RefCounted in _index.items():
		result.append(item as ModelSpec)
	return result


func size() -> int:
	return _index.size()
