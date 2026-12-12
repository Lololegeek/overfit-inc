extends SceneTree
## Outil d'équilibrage : affiche le score attendu de chaque modèle sur chaque bench.
## Usage : godot --headless --path . -s tools/bench_table.gd [-- <quantification>]
## Quantification par défaut : fp16.


func _init() -> void:
	var reader: DataReader = DataReader.new()
	var models: ModelCatalog = ModelCatalog.load_file(reader)
	var quants: QuantizationCatalog = QuantizationCatalog.load_file(reader)
	var benches: BenchCatalog = BenchCatalog.load_file(reader)
	var scaling: ScalingCoefficients = ScalingCoefficients.load_file(reader)
	if reader.has_errors():
		for error: String in reader.errors():
			printerr(error)
		quit(1)
		return

	var args: PackedStringArray = OS.get_cmdline_user_args()
	var quant_id: StringName = StringName(args[0]) if args.size() > 0 else &"fp16"
	var quant: Quantization = quants.find(quant_id)
	if quant == null:
		printerr("Quantification inconnue : %s" % quant_id)
		quit(1)
		return

	var header: String = "%-22s %7s" % ["Modèle (%s)" % quant.label, "Perte"]
	for bench: BenchDef in benches.all():
		header += " %12s" % bench.name
	print(header)
	for model: ModelSpec in models.all():
		var line: String = "%-22s %7.3f" % [model.name, ModelQuality.loss(model, quant, scaling)]
		for bench: BenchDef in benches.all():
			line += " %12.1f" % BenchScore.expected(model, quant, bench, scaling)
		print(line)
	quit(0)
