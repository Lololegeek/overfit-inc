class_name GpuSpec
extends RefCounted
## Caractéristiques d'un modèle de GPU (catalogue data/gpus.json).
## Specs inspirées du matériel réel ; le matériel bancal peut mentir sur sa VRAM.

enum Segment { CONSUMER, WORKSTATION, DATACENTER }

const SEGMENTS: Dictionary[String, int] = {
	"consumer": Segment.CONSUMER,
	"workstation": Segment.WORKSTATION,
	"datacenter": Segment.DATACENTER,
}

var id: StringName
var name: String
var vendor: String
var segment: Segment
## VRAM réellement utilisable, en Go.
var vram_gb: float
## VRAM annoncée sur la boîte, en Go (égale à vram_gb pour le matériel honnête).
var advertised_vram_gb: float
## Bande passante mémoire, en Go/s : elle fixe la vitesse de génération.
var bandwidth_gbps: float
## Puissance de calcul FP16 dense, en TFLOPS : elle fixe le traitement du prompt et le plafond en batch.
var fp16_tflops: float
var power_watts: float
var price_eur: int
## Probabilité de panne par jour d'utilisation.
var failure_rate_per_day: float
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> GpuSpec:
	var gpu: GpuSpec = GpuSpec.new()
	gpu.id = StringName(reader.read_string(data, "id", context))
	gpu.name = reader.read_string(data, "name", context)
	gpu.vendor = reader.read_string(data, "vendor", context)
	var segment_name: String = reader.read_string(data, "segment", context)
	if SEGMENTS.has(segment_name):
		gpu.segment = SEGMENTS[segment_name] as Segment
	elif not segment_name.is_empty():
		reader.add_error(context, "segment inconnu « %s »" % segment_name)
	gpu.vram_gb = reader.read_float(data, "vram_gb", context, 1.0, 1024.0)
	gpu.advertised_vram_gb = reader.read_optional_float(data, "advertised_vram_gb", context, gpu.vram_gb, 1.0, 1024.0)
	gpu.bandwidth_gbps = reader.read_float(data, "bandwidth_gbps", context, 10.0, 100_000.0)
	gpu.fp16_tflops = reader.read_float(data, "fp16_tflops", context, 0.1, 100_000.0)
	gpu.power_watts = reader.read_float(data, "power_watts", context, 1.0, 10_000.0)
	gpu.price_eur = reader.read_int(data, "price_eur", context, 0)
	gpu.failure_rate_per_day = reader.read_optional_float(data, "failure_rate_per_day", context, 0.0005, 0.0, 1.0)
	gpu.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	if gpu.advertised_vram_gb < gpu.vram_gb:
		reader.add_error(context, "la VRAM annoncée ne peut pas être inférieure à la VRAM réelle")
	return gpu


## Vrai si la VRAM annoncée dépasse la VRAM réelle (matériel bancal).
func is_mislabeled() -> bool:
	return advertised_vram_gb > vram_gb
