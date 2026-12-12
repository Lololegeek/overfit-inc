class_name LabCodec
extends RefCounted
## Labo ⇄ dictionnaire de sauvegarde : RNG, projet en cours et modèles sortis.
## Les fiches des modèles reprennent le format de data/open_weight_models.json.


static func encode(lab: Lab) -> Dictionary:
	var models: Array[Dictionary] = []
	for model: ModelSpec in lab.models:
		models.append(encode_model(model))
	return {
		"rng": lab.rng.to_dict(),
		"run": lab.run.to_dict() if lab.run != null else {},
		"models": models,
		"next_number": lab.next_number,
	}


static func decode_into(lab: Lab, data: Dictionary) -> void:
	if data.is_empty():
		return
	lab.rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	var run: Dictionary = SaveRead.dict(data, "run")
	lab.run = null if run.is_empty() else TrainingRun.from_dict(run)
	lab.models.clear()
	for raw: Dictionary in SaveRead.dicts(data, "models"):
		var reader: DataReader = DataReader.new()
		var model: ModelSpec = ModelSpec.from_dict(raw, "sauvegarde", reader)
		if not reader.has_errors():
			lab.models.append(model)
	lab.next_number = maxi(SaveRead.int_of(data, "next_number", 1), lab.models.size() + 1)


static func encode_model(model: ModelSpec) -> Dictionary:
	return {
		"id": String(model.id), "name": model.name, "publisher": model.publisher, "family": model.family,
		"architecture": ModelSpec.ARCHITECTURES.find_key(model.architecture),
		"params_b": model.params_b, "active_params_b": model.active_params_b,
		"advertised_params_b": model.advertised_params_b, "context_length": model.context_length,
		"training_tokens_t": model.training_tokens_t, "data_quality": model.data_quality,
		"kv_kb_per_token": model.kv_kb_per_token, "license": model.license, "open_weights": model.open_weights,
		"skills": SaveRead.scores_to_dict(model.skills), "flavor_text": model.flavor_text,
	}
