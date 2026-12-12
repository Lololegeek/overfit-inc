class_name ClientCatalog
extends RefCounted
## Catalogue des types de clients.

const DEFAULT_PATH: String = "res://data/clients.json"
const ROOT_KEY: String = "clients"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, benches: BenchCatalog, path: String = DEFAULT_PATH) -> ClientCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader, benches)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader,
		benches: BenchCatalog) -> ClientCatalog:
	var catalog: ClientCatalog = ClientCatalog.new()
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var client: ClientProfile = ClientProfile.from_dict(records[i], context, reader)
		for bench_id: String in client.quality_benches:
			if benches.find(StringName(bench_id)) == null:
				reader.add_error(context, "bench inconnu « %s »" % bench_id)
		catalog._index.add(client.id, client, context, reader)
	return catalog


func find(id: StringName) -> ClientProfile:
	return _index.find(id) as ClientProfile


func all() -> Array[ClientProfile]:
	var result: Array[ClientProfile] = []
	for item: RefCounted in _index.items():
		result.append(item as ClientProfile)
	return result


## Clients qui acceptent de travailler avec une entreprise de cette réputation.
func available_at(reputation: float) -> Array[ClientProfile]:
	var result: Array[ClientProfile] = []
	for client: ClientProfile in all():
		if client.is_available_at(reputation):
			result.append(client)
	return result


func size() -> int:
	return _index.size()
