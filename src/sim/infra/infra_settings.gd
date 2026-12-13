class_name InfraSettings
extends RefCounted
## Réglages du matériel acheté (data/infrastructure.json) : prix du châssis,
## revente, réparations, palier requis selon le prix d'un GPU, lieux et textes.

const DEFAULT_PATH: String = "res://data/infrastructure.json"
const ROOT_KEY: String = "infrastructure"

var chassis_cents: int
## Part du prix d'achat récupérée à la revente.
var resale_ratio: float
var max_gpus_per_server: int
## Réparation d'une panne : cette part du prix d'un GPU.
var repair_ratio: float
## Prix d'un GPU (en euros) à partir duquel chaque palier est exigé.
var gpu_tier_prices_eur: Array[float] = []
var build_lines: PackedStringArray
var failure_lines: PackedStringArray
var sites: Array[SiteDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> InfraSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> InfraSettings:
	var settings: InfraSettings = InfraSettings.new()
	settings.chassis_cents = roundi(reader.read_float(data, "chassis_eur", context, 0.0) * EconomySettings.CENTS_PER_EURO)
	settings.resale_ratio = reader.read_float(data, "resale_ratio", context, 0.0, 1.0)
	settings.max_gpus_per_server = reader.read_int(data, "max_gpus_per_server", context, 1, 64)
	settings.repair_ratio = reader.read_float(data, "repair_ratio", context, 0.0, 10.0)
	var raw_prices: Variant = data.get("gpu_tier_prices_eur")
	if raw_prices is Array and not (raw_prices as Array).is_empty():
		for value: Variant in raw_prices as Array:
			settings.gpu_tier_prices_eur.append(float(value) if value is float or value is int else 0.0)
	else:
		reader.add_error(context, "« gpu_tier_prices_eur » doit être une liste de prix")
	settings.build_lines = reader.read_string_list(data, "build_lines", context)
	settings.failure_lines = reader.read_string_list(data, "failure_lines", context)
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "sites", context):
		var site: SiteDef = SiteDef.from_dict(record, "%s.sites" % context, reader)
		if ids.has(site.id):
			reader.add_error(context, "lieu en double « %s »" % site.id)
		ids[site.id] = true
		settings.sites.append(site)
	if settings.sites.is_empty() or not settings.sites[0].is_free():
		reader.add_error(context, "le premier lieu doit être gratuit (le garage)")
	return settings


func find_site(id: StringName) -> SiteDef:
	for site: SiteDef in sites:
		if site.id == id:
			return site
	return null


## Le lieu de départ (le garage).
func home_site() -> SiteDef:
	return sites[0] if not sites.is_empty() else null


## Palier exigé pour acheter ce GPU.
func gpu_min_tier(gpu: GpuSpec) -> int:
	var tier: int = 0
	for i: int in gpu_tier_prices_eur.size():
		if gpu.price_eur >= gpu_tier_prices_eur[i]:
			tier = i
	return tier
