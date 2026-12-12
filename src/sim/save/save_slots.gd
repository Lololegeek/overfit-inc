class_name SaveSlots
extends RefCounted
## Trois emplacements de sauvegarde, un fichier JSON chacun.

const SLOT_COUNT: int = 3
const DEFAULT_DIR: String = "user://saves"

var base_dir: String


func _init(directory: String = DEFAULT_DIR) -> void:
	base_dir = directory


func path(slot: int) -> String:
	return "%s/slot_%d.json" % [base_dir, slot]


func is_valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


func exists(slot: int) -> bool:
	return is_valid_slot(slot) and FileAccess.file_exists(path(slot))


## Premier emplacement vide, ou 0 s'ils sont tous pris.
func first_empty() -> int:
	for slot: int in range(1, SLOT_COUNT + 1):
		if not exists(slot):
			return slot
	return 0


## Écrit la sauvegarde. Renvoie une erreur lisible, ou "".
func write(slot: int, data: Dictionary) -> String:
	if not is_valid_slot(slot):
		return "Emplacement de sauvegarde invalide."
	DirAccess.make_dir_recursive_absolute(base_dir)
	var file: FileAccess = FileAccess.open(path(slot), FileAccess.WRITE)
	if file == null:
		return "Impossible d'écrire la sauvegarde (%s)." % error_string(FileAccess.get_open_error())
	file.store_string(JSON.stringify(data, "\t", false, true))
	file.close()
	return ""


## Emplacement enregistré le plus récemment, ou 0 s'il n'y en a aucun.
func latest() -> int:
	var best: int = 0
	var best_time: int = -1
	for slot: int in range(1, SLOT_COUNT + 1):
		if not exists(slot):
			continue
		var saved_at: int = SaveRead.int_of(read(slot), "saved_at")
		if saved_at > best_time:
			best = slot
			best_time = saved_at
	return best


## Contenu de la sauvegarde, ou un dictionnaire vide.
func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(slot)))
	return parsed if parsed is Dictionary else {}


func delete(slot: int) -> void:
	if exists(slot):
		DirAccess.remove_absolute(path(slot))


## Résumé d'une ligne : « Jour 12 · 4 230 € · palier Startup », ou "" si vide.
func summary(slot: int, game_data: GameData) -> String:
	var data: Dictionary = read(slot)
	if data.is_empty():
		return ""
	var clock: GameClock = GameClock.from_dict(SaveRead.dict(data, "clock"))
	var company: Dictionary = SaveRead.dict(data, "company")
	var cash: int = SaveRead.int_of(SaveRead.dict(company, "ledger"), "balance_cents")
	var tier: TierDef = game_data.tiers.at(SaveRead.int_of(company, "tier"))
	var when: String = Time.get_datetime_string_from_unix_time(SaveRead.int_of(data, "saved_at"), true)
	if SaveRead.bool_of(company, "sandbox"):
		return "Sandbox · jour %d · enregistré le %s" % [clock.day() + 1, when]
	return "Jour %d · %s · palier %s · enregistré le %s" % [clock.day() + 1, Money.format(cash), tier.name, when]
