class_name MountDef
extends RefCounted
## Un emplacement d'un plan de montage : quelle pièce y va, où, après quoi, et
## le geste à faire une fois qu'elle est posée (visser, enfoncer, presser…).

const WORK_SQUEEZE: StringName = &"squeeze"

var id: StringName
var label: String
## Famille de composant choisie à la commande, vide pour une pièce fixe.
var kind: StringName
## Modèle 3D fixe, vide si le composant choisi donne le sien.
var model: String
## Modèle une fois posé, s'il change (la seringue laisse une noisette de pâte).
var placed_model: String
## Emplacement dans lequel il se trouve (la RAM est sur la carte mère), ou vide.
var parent: StringName
var position: Vector3
## Rotation en degrés.
var rotation: Vector3
## Orientation de la pièce posée à plat sur l'établi, en attendant.
var lay: Vector3
var scale: float = 1.0
## Emplacements à finir avant celui-ci.
var after: Array[StringName] = []
## Emplacements que celui-ci recouvre : on peut les oublier dessous.
var over: Array[StringName] = []
## Points à travailler, dans le repère de la pièce.
var points: PackedVector3Array = []
var verb: String
var work: StringName
var hint: String
## Se pose après l'essai de mise sous tension (capot, vitre).
var last: bool = false
## Peut être oublié : l'essai échoue alors avec `fault`.
var forgettable: bool = false
var fault: String
## Articulation du robot animée en jeu (LegL, ArmR, Rotor…), vide sinon.
var joint: StringName
## Caché une fois le robot fermé : absent des robots de la rue.
var inside: bool = false
## Rang du GPU dans la machine (0 : pas un GPU).
var gpu_index: int = 0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> MountDef:
	var mount: MountDef = MountDef.new()
	mount.id = StringName(reader.read_string(data, "id", context))
	mount.label = reader.read_string(data, "label", context)
	mount._read_common(data, "%s.%s" % [context, mount.id], reader)
	mount.position = vector(data, "at", context, reader)
	if mount.kind.is_empty() and mount.model.is_empty():
		reader.add_error(context, "« %s » n'a ni famille ni modèle" % mount.id)
	return mount


## Emplacement d'une carte graphique ou de son câble, répété par le plan.
static func repeated(data: Dictionary, mount_id: StringName, mount_label: String, at: Vector3, context: String, reader: DataReader) -> MountDef:
	var mount: MountDef = MountDef.new()
	mount.id = mount_id
	mount.label = mount_label
	mount._read_common(data, context, reader)
	mount.position = at
	return mount


func _read_common(data: Dictionary, context: String, reader: DataReader) -> void:
	kind = StringName(reader.read_optional_string(data, "kind", context))
	model = reader.read_optional_string(data, "model", context)
	placed_model = reader.read_optional_string(data, "placed", context)
	parent = StringName(reader.read_optional_string(data, "in", context))
	rotation = vector(data, "rot", context, reader)
	lay = vector(data, "lay", context, reader)
	scale = reader.read_optional_float(data, "scale", context, 1.0, 0.05, 10.0)
	after = _ids(data, "after")
	over = _ids(data, "over")
	for raw: Variant in data.get("points", []) as Array:
		points.append(_to_vector(raw, context, reader))
	verb = reader.read_optional_string(data, "verb", context)
	work = StringName(reader.read_optional_string(data, "work", context))
	hint = reader.read_optional_string(data, "hint", context)
	last = reader.read_optional_bool(data, "last", context, false)
	forgettable = reader.read_optional_bool(data, "forget", context, false)
	fault = reader.read_optional_string(data, "fault", context)
	joint = StringName(reader.read_optional_string(data, "joint", context))
	inside = reader.read_optional_bool(data, "inside", context, false)


func is_squeezed() -> bool:
	return work == WORK_SQUEEZE


## Pose dans le repère du parent.
func transform() -> Transform3D:
	return Transform3D(basis_of(rotation).scaled(Vector3.ONE * scale), position)


static func basis_of(degrees: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z)))


static func vector(data: Dictionary, key: String, context: String, reader: DataReader) -> Vector3:
	return _to_vector(data[key], context, reader) if data.has(key) else Vector3.ZERO


static func _to_vector(raw: Variant, context: String, reader: DataReader) -> Vector3:
	var values: Array = raw as Array if raw is Array else []
	if values.size() != 3:
		reader.add_error(context, "un point doit avoir trois coordonnées")
		return Vector3.ZERO
	return Vector3(float(values[0]), float(values[1]), float(values[2]))


static func _ids(data: Dictionary, key: String) -> Array[StringName]:
	var result: Array[StringName] = []
	for raw: Variant in data.get(key, []) as Array:
		result.append(StringName(str(raw)))
	return result
