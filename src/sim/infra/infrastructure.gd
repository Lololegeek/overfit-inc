class_name Infrastructure
extends RefCounted
## Matériel possédé par le joueur : les lieux achetés et la numérotation des
## serveurs montés. Les serveurs eux-mêmes sont des `Deployment` de l'entreprise
## (avec un `site_id`), pour servir des contrats comme les autres.

const SERVER_ID_PREFIX: String = "own_"
const RNG_SALT: int = 0x1F4A

var sites: Array[StringName] = []
var next_server_number: int = 1
## Pannes du matériel possédé : tirage séparé pour ne pas déranger le reste.
var rng: RngService


static func create(settings: InfraSettings, seed_value: int) -> Infrastructure:
	var infra: Infrastructure = Infrastructure.new()
	infra.rng = RngService.new(seed_value ^ RNG_SALT)
	for site: SiteDef in settings.sites:
		if site.is_free():
			infra.sites.append(site.id)
	return infra


func owns(site_id: StringName) -> bool:
	return sites.has(site_id)


func next_server_id() -> StringName:
	return StringName("%s%d" % [SERVER_ID_PREFIX, next_server_number])


func to_dict() -> Dictionary:
	var owned: Array[String] = []
	for site_id: StringName in sites:
		owned.append(String(site_id))
	return {"sites": owned, "next_server_number": next_server_number, "rng": rng.to_dict()}


func load_dict(data: Dictionary) -> void:
	for site_id: String in SaveRead.texts(data, "sites"):
		if not sites.has(StringName(site_id)):
			sites.append(StringName(site_id))
	next_server_number = maxi(1, SaveRead.int_of(data, "next_server_number", 1))
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
