class_name Prologue
extends RefCounted
## Où en est le prologue guidé de la partie : l'étape en cours, ou fini
## (terminé, passé, ou partie d'avant le prologue). Sauvegardé avec l'entreprise.

var step: int = 0
var finished: bool = false
var skipped: bool = false


func is_active() -> bool:
	return not finished


## Passe à l'étape suivante ; vrai si c'était la dernière.
func advance(total: int) -> bool:
	if finished:
		return false
	step += 1
	if step >= total:
		finished = true
	return finished


func skip() -> void:
	finished = true
	skipped = true


func to_dict() -> Dictionary:
	return {"step": step, "finished": finished, "skipped": skipped}


## Une sauvegarde sans prologue (faite avant lui) le considère comme fini.
func load_dict(data: Dictionary) -> void:
	if data.is_empty():
		finished = true
		return
	step = SaveRead.int_of(data, "step")
	finished = SaveRead.bool_of(data, "finished", true)
	skipped = SaveRead.bool_of(data, "skipped", false)
