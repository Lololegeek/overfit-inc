class_name SaveMigrator
extends RefCounted
## Met une sauvegarde au format courant. Quand le format changera, chaque
## changement ajoutera une étape « vN vers vN+1 » dans `migrate`. Une
## sauvegarde plus récente que le jeu, ou sans version, est refusée.
##
## v1 : premier format (horloge, saison, machines, contrats, prêts, marché,
##      événements, mails).

const CURRENT_VERSION: int = 1


## Renvoie la sauvegarde migrée, ou un dictionnaire vide si elle est refusée.
## `errors` reçoit la raison du refus.
static func migrate(data: Dictionary, errors: Array[String]) -> Dictionary:
	if not data.has("version"):
		errors.append("Sauvegarde sans numéro de version.")
		return {}
	var version: int = SaveRead.int_of(data, "version")
	if version > CURRENT_VERSION:
		errors.append("Sauvegarde faite avec une version plus récente du jeu (format %d)." % version)
		return {}
	if version < 1:
		errors.append("Format de sauvegarde inconnu (%d)." % version)
		return {}
	return data.duplicate(true)
