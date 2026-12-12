class_name CompetitorDef
extends RefCounted
## Concurrent décrit dans data/competitors.json : sa personnalité, son rythme
## de sortie, ses scores de départ et ses annonces.

var id: StringName
var name: String
var tagline: String
var personality: String
## Jours entre deux sorties, tirés dans [x, y].
var release_every_days: Vector2i
## Gain de score par sortie et par bench, tiré dans [x, y].
var score_gain: Vector2
var starting_scores: Dictionary[StringName, float] = {}
var model_family: String
var model_suffixes: PackedStringArray
## Annonces de sortie ; « {model} » est remplacé par le nom du modèle.
var announcement_lines: PackedStringArray
## Polémiques et rumeurs qui font l'actualité entre deux sorties.
var drama_lines: PackedStringArray = []


static func from_dict(data: Dictionary, context: String, reader: DataReader, benches: BenchCatalog) -> CompetitorDef:
	var def: CompetitorDef = CompetitorDef.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.name = reader.read_string(data, "name", context)
	def.tagline = reader.read_string(data, "tagline", context)
	def.personality = reader.read_string(data, "personality", context)
	var every: Vector2 = reader.read_range(data, "release_every_days", context, 1.0, 365.0)
	def.release_every_days = Vector2i(roundi(every.x), roundi(every.y))
	def.score_gain = reader.read_range(data, "score_gain", context, 0.0, 50.0)
	def.starting_scores = reader.read_optional_float_map(data, "starting_scores", context)
	for bench: BenchDef in benches.all():
		if not def.starting_scores.has(bench.id):
			reader.add_error(context, "score de départ manquant pour le bench « %s »" % bench.id)
	for bench_id: StringName in def.starting_scores:
		if benches.find(bench_id) == null:
			reader.add_error(context, "bench inconnu « %s »" % bench_id)
	def.model_family = reader.read_string(data, "model_family", context)
	def.model_suffixes = reader.read_string_list(data, "model_suffixes", context)
	def.announcement_lines = reader.read_string_list(data, "announcement_lines", context)
	if data.has("drama_lines"):
		def.drama_lines = reader.read_string_list(data, "drama_lines", context)
	return def
