class_name BootHandoff
extends RefCounted
## Ce que l'écran de démarrage transmet à la scène de jeu : les données déjà
## lues (pour ne pas relire les JSON) et le choix fait sur l'écran titre.
## Chaque valeur ne sert qu'une fois : un redémarrage repart de zéro.

const NONE: StringName = &""
const NEW_GAME: StringName = &"new_game"
const SANDBOX: StringName = &"sandbox"
const LOAD: StringName = &"load"

static var _data: GameData = null
static var _choice: StringName = NONE
static var _slot: int = 0


static func give_data(data: GameData) -> void:
	_data = data


## Données lues par l'écran de démarrage, ou null (elles ne servent qu'une fois).
static func take_data() -> GameData:
	var data: GameData = _data
	_data = null
	return data


static func choose(choice: StringName, slot: int = 0) -> void:
	_choice = choice
	_slot = slot


## Choix de l'écran titre, ou NONE s'il n'y en a pas (ou s'il a déjà servi).
static func take_choice() -> StringName:
	var choice: StringName = _choice
	_choice = NONE
	return choice


## Emplacement à charger pour le choix LOAD.
static func slot() -> int:
	return _slot
