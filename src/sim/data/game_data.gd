class_name GameData
extends RefCounted
## Toutes les données statiques du jeu (catalogues et coefficients), chargées en une fois.
## Les erreurs de tous les fichiers sont regroupées : le jeu peut les afficher toutes.

var gpus: GpuCatalog
var models: ModelCatalog
var quantizations: QuantizationCatalog
var benches: BenchCatalog
var perf: PerfCoefficients
var scaling: ScalingCoefficients
var clients: ClientCatalog
var economy: EconomySettings
var _errors: Array[String] = []


static func load_all() -> GameData:
	var reader: DataReader = DataReader.new()
	var data: GameData = GameData.new()
	data.gpus = GpuCatalog.load_file(reader)
	data.models = ModelCatalog.load_file(reader)
	data.quantizations = QuantizationCatalog.load_file(reader)
	data.benches = BenchCatalog.load_file(reader)
	data.perf = PerfCoefficients.load_file(reader)
	data.scaling = ScalingCoefficients.load_file(reader)
	data.clients = ClientCatalog.load_file(reader, data.benches)
	data.economy = EconomySettings.load_file(reader, data.gpus)
	data._errors = reader.errors()
	return data


func is_valid() -> bool:
	return _errors.is_empty()


func errors() -> Array[String]:
	return _errors.duplicate()


## Résumé lisible, par exemple "20 GPU · 18 modèles · 7 quantifications · 4 benchs · 5 clients".
func summary() -> String:
	return "%d GPU · %d modèles · %d quantifications · %d benchs · %d clients" % [
		gpus.size(), models.size(), quantizations.size(), benches.size(), clients.size(),
	]
