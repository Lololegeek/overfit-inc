class_name TestReport
extends RefCounted
## Résultat d'une mise sous tension : ce qui cloche, et les pièces revenues
## sur l'établi pour réparer.

## Emplacements fautifs.
var faults: Array[StringName] = []
var returned: Array[StringName] = []
var lines: PackedStringArray = []


func add(mount_id: StringName, text: String) -> void:
	faults.append(mount_id)
	if not lines.has(text):
		lines.append(text)


func passed() -> bool:
	return faults.is_empty()
