class_name ServerOffer
extends RefCounted
## Serveur proposé à la location par un hébergeur. Un hébergeur bancal peut
## annoncer un matériel (`advertised_gpu`) et livrer autre chose (`gpu`).

const CENTS_PER_EURO: int = 100

var id: StringName
var name: String
var provider_id: StringName
## Matériel réellement livré.
var gpu: GpuSpec
var gpu_count: int
## Matériel affiché dans la boutique (le même que `gpu` pour une offre honnête).
var advertised_gpu: GpuSpec
var advertised_gpu_count: int
var price_per_day_cents: int
var setup_fee_cents: int
var flavor_text: String
## Palier de l'entreprise nécessaire pour louer ce serveur (0 = dès le garage).
var min_tier: int = 0


static func from_dict(data: Dictionary, context: String, reader: DataReader, gpus: GpuCatalog,
		owner_id: StringName) -> ServerOffer:
	var offer: ServerOffer = ServerOffer.new()
	offer.id = StringName(reader.read_string(data, "id", context))
	offer.name = reader.read_string(data, "name", context)
	offer.provider_id = owner_id
	offer.gpu = _read_gpu(data, "gpu", context, reader, gpus)
	offer.gpu_count = reader.read_int(data, "gpu_count", context, 1, 64)
	offer.advertised_gpu = offer.gpu
	if data.has("advertised_gpu"):
		offer.advertised_gpu = _read_gpu(data, "advertised_gpu", context, reader, gpus)
	offer.advertised_gpu_count = offer.gpu_count
	if data.has("advertised_gpu_count"):
		offer.advertised_gpu_count = reader.read_int(data, "advertised_gpu_count", context, 1, 64)
	offer.price_per_day_cents = roundi(reader.read_float(data, "price_per_day_eur", context, 0.0) * CENTS_PER_EURO)
	offer.setup_fee_cents = roundi(reader.read_float(data, "setup_fee_eur", context, 0.0) * CENTS_PER_EURO)
	offer.flavor_text = reader.read_string(data, "flavor_text", context)
	if data.has("min_tier"):
		offer.min_tier = reader.read_int(data, "min_tier", context, 0, 10)
	return offer


static func _read_gpu(data: Dictionary, key: String, context: String, reader: DataReader, gpus: GpuCatalog) -> GpuSpec:
	var gpu_id: StringName = StringName(reader.read_string(data, key, context))
	var found: GpuSpec = gpus.find(gpu_id)
	if found == null:
		reader.add_error(context, "GPU inconnu « %s »" % gpu_id)
	return found


## Vrai si le serveur livré n'est pas celui de la vitrine.
func is_misleading() -> bool:
	return advertised_gpu != gpu or advertised_gpu_count != gpu_count


## « 4 × GeFarce RTX 4090 · 96 Go », tel qu'annoncé en vitrine.
func advertised_label() -> String:
	return _hardware_label(advertised_gpu, advertised_gpu_count)


## Le matériel vraiment livré, révélé une fois le serveur loué.
func delivered_label() -> String:
	return _hardware_label(gpu, gpu_count)


static func _hardware_label(spec: GpuSpec, count: int) -> String:
	if spec == null:
		return "?"
	return "%d × %s · %.0f Go" % [count, spec.name, spec.advertised_vram_gb * count]
