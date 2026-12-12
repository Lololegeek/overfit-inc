class_name GpuCatalog
extends RefCounted
## Catalogue des GPU disponibles dans le jeu.

const DEFAULT_PATH: String = "res://data/gpus.json"
const ROOT_KEY: String = "gpus"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> GpuCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader) -> GpuCatalog:
	var catalog: GpuCatalog = GpuCatalog.new()
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var gpu: GpuSpec = GpuSpec.from_dict(records[i], context, reader)
		catalog._index.add(gpu.id, gpu, context, reader)
	return catalog


func find(id: StringName) -> GpuSpec:
	return _index.find(id) as GpuSpec


func all() -> Array[GpuSpec]:
	var result: Array[GpuSpec] = []
	for item: RefCounted in _index.items():
		result.append(item as GpuSpec)
	return result


func size() -> int:
	return _index.size()
