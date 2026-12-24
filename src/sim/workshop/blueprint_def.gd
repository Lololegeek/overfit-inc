class_name BlueprintDef
extends RefCounted
## Plan de montage (data/blueprints.json) : la pièce de base posée sur l'établi
## (boîtier, châssis, corps du robot) et tous les emplacements à remplir. Sert
## aussi à dessiner les robots finis : même plan, mêmes pièces.

const FORM_PC: StringName = &"pc"
const FORM_SERVER: StringName = &"server"
const FORM_ROBOT: StringName = &"robot"

var id: StringName
var name: String
var form: StringName
## Allure du robot (RobotChassis.look), vide pour une machine.
var look: StringName
## Échelle du robot fini par rapport au plan.
var size: float = 1.0
var base_kind: StringName
var base_model: String
var base_position: Vector3
## Pose du plan sur l'établi (repère : milieu du plateau).
var frame: Transform3D
var frame_scale: float = 1.0
var stand_model: String
var stand_position: Vector3
var stand_scale: float = 1.0
var _fixed: Array[MountDef] = []
var _gpus: Array[MountDef] = []
var _cables: Array[MountDef] = []
## Cartes graphiques alimentées par câble.
var _cable_share: int = 1


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> BlueprintDef:
	var plan: BlueprintDef = BlueprintDef.new()
	plan.id = StringName(reader.read_string(data, "id", context))
	context = "%s.%s" % [context, plan.id]
	plan.name = reader.read_string(data, "name", context)
	plan.form = StringName(reader.read_string(data, "form", context))
	plan.look = StringName(reader.read_optional_string(data, "look", context))
	plan.size = reader.read_optional_float(data, "size", context, 1.0, 0.1, 10.0)
	var base: Dictionary = data.get("base", {}) as Dictionary
	plan.base_kind = StringName(reader.read_optional_string(base, "kind", context))
	plan.base_model = reader.read_optional_string(base, "model", context)
	plan.base_position = MountDef.vector(base, "at", context, reader)
	var raw_frame: Dictionary = data.get("frame", {}) as Dictionary
	plan.frame_scale = reader.read_optional_float(raw_frame, "scale", context, 1.0, 0.05, 5.0)
	plan.frame = Transform3D(MountDef.basis_of(MountDef.vector(raw_frame, "rot", context, reader)).scaled(Vector3.ONE * plan.frame_scale),
			MountDef.vector(raw_frame, "at", context, reader))
	if data.has("stand"):
		var stand: Dictionary = data["stand"] as Dictionary
		plan.stand_model = reader.read_string(stand, "model", context)
		plan.stand_position = MountDef.vector(stand, "at", context, reader)
		plan.stand_scale = reader.read_optional_float(stand, "scale", context, 1.0, 0.05, 5.0)
	for record: Dictionary in reader.read_records(data, "mounts", context):
		plan._fixed.append(MountDef.from_dict(record, context, reader))
	if data.has("gpu"):
		plan._read_gpus(data["gpu"] as Dictionary, context, reader)
	plan._check(context, reader)
	return plan


func max_gpus() -> int:
	return _gpus.size()


## Emplacements d'une machine de `gpu_count` cartes : les capots en dernier.
func mounts(gpu_count: int = 0) -> Array[MountDef]:
	var result: Array[MountDef] = []
	for mount: MountDef in _fixed:
		if not mount.last:
			result.append(mount)
	var cards: int = mini(gpu_count, _gpus.size())
	result.append_array(_gpus.slice(0, cards))
	for i: int in cards:
		if i % _cable_share == 0:
			result.append(_cables[i])
	for mount: MountDef in _fixed:
		if mount.last:
			result.append(mount)
	return result


func _read_gpus(data: Dictionary, context: String, reader: DataReader) -> void:
	var cable: Dictionary = data.get("cable", {}) as Dictionary
	_cable_share = maxi(1, reader.read_int(cable, "share", context, 1))
	var slots: Array = data.get("slots", []) as Array
	for i: int in slots.size():
		var at: Vector3 = MountDef.vector({"at": slots[i]}, "at", context, reader)
		var card: MountDef = MountDef.repeated(data, StringName("gpu_%d" % (i + 1)), "Carte graphique", at, context, reader)
		card.gpu_index = i + 1
		_gpus.append(card)
		var plug: MountDef = MountDef.repeated(cable, StringName("gpu_power_%d" % (i + 1)), "Câble de carte graphique",
				MountDef.vector(cable, "at", context, reader), context, reader)
		plug.parent = card.id
		plug.after = [card.id]
		plug.forgettable = true
		plug.hint = "Son câble d'alimentation, sinon c'est un presse-papiers à ventilateurs."
		_cables.append(plug)


func _check(context: String, reader: DataReader) -> void:
	var known: Dictionary[StringName, bool] = {}
	for mount: MountDef in mounts(_gpus.size()):
		if known.has(mount.id):
			reader.add_error(context, "emplacement en double « %s »" % mount.id)
		known[mount.id] = true
	for mount: MountDef in mounts(_gpus.size()):
		for other: StringName in mount.after + mount.over + ([mount.parent] if not mount.parent.is_empty() else [] as Array[StringName]):
			if not known.has(other):
				reader.add_error(context, "« %s » dépend de « %s », qui n'existe pas" % [mount.id, other])
