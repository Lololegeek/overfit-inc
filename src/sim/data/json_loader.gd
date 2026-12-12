class_name JsonLoader
extends RefCounted
## Chargement des fichiers de données JSON.
##
## Format attendu d'un catalogue : { "version": 1, "<clé>": [ { ... }, ... ] }.
## Les erreurs (fichier absent, JSON invalide, structure inattendue) sont
## ajoutées au DataReader ; le résultat est alors vide.


## Charge un objet JSON racine. Renvoie {} en cas d'erreur.
static func load_object(path: String, reader: DataReader) -> Dictionary:
	if not FileAccess.file_exists(path):
		reader.add_error(path, "fichier introuvable")
		return {}
	var json: JSON = JSON.new()
	var status: Error = json.parse(FileAccess.get_file_as_string(path))
	if status != OK:
		reader.add_error(path, "JSON invalide ligne %d : %s" % [json.get_error_line(), json.get_error_message()])
		return {}
	if not json.data is Dictionary:
		reader.add_error(path, "la racine doit être un objet")
		return {}
	return json.data


## Charge la liste d'objets rangée sous `root_key`.
static func load_records(path: String, root_key: String, reader: DataReader) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	var root: Dictionary = load_object(path, reader)
	if root.is_empty():
		return records
	var raw: Variant = root.get(root_key)
	if not raw is Array:
		reader.add_error(path, "clé « %s » absente ou pas une liste" % root_key)
		return records
	var index: int = 0
	for item: Variant in raw as Array:
		if item is Dictionary:
			records.append(item)
		else:
			reader.add_error("%s[%d]" % [path, index], "l'entrée doit être un objet")
		index += 1
	return records
