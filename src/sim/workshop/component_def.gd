class_name ComponentDef
extends RefCounted
## Un composant vendu au rayon pièces (data/components.json) : son prix, ce
## avec quoi il est compatible, et ce qu'il fait aux pannes de la machine.

const FORM_ANY: StringName = &"any"

var id: StringName
## Famille : case, motherboard, cpu, paste, cooler, ram, nvme, psu, fan, battery, brain, fasteners.
var kind: StringName
## Montage visé : pc, server, robot ou any.
var form: StringName
var name: String
## Prix du lot (les deux barrettes, les trois ventilateurs…). Négatif : remise sur le kit d'un robot.
var price_cents: int
## Modèle 3D (sous assets/models/, sans extension), vide si rien ne se voit.
var model: String
var socket: String
var ram: String
## Consommation, et puissance fournie par une alimentation.
var watts: float
var power: float
## Multiplie le risque de panne (moins de 1 : plus fiable).
var fail: float
## Chance d'arriver mort dans son carton.
var doa: float
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ComponentDef:
	var part: ComponentDef = ComponentDef.new()
	part.id = StringName(reader.read_string(data, "id", context))
	part.kind = StringName(reader.read_string(data, "kind", context))
	part.form = StringName(reader.read_string(data, "form", context))
	part.name = reader.read_string(data, "name", context)
	part.price_cents = roundi(reader.read_float(data, "price_eur", context, -1000.0) * EconomySettings.CENTS_PER_EURO)
	part.model = reader.read_optional_string(data, "model", context)
	part.socket = reader.read_optional_string(data, "socket", context)
	part.ram = reader.read_optional_string(data, "ram", context)
	part.watts = reader.read_optional_float(data, "watts", context, 0.0, 0.0, 2000.0)
	part.power = reader.read_optional_float(data, "power", context, 0.0, 0.0, 20000.0)
	part.fail = reader.read_optional_float(data, "fail", context, 1.0, 0.1, 5.0)
	part.doa = reader.read_optional_float(data, "doa", context, 0.0, 0.0, 1.0)
	part.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	return part


func fits_form(target: StringName) -> bool:
	return form == FORM_ANY or form == target


## Fiabilité en étoiles, de 1 (ça va fumer) à 5.
func stars() -> int:
	return clampi(roundi(3.0 - (fail - 1.0) * 5.0 - doa * 4.0), 1, 5)
