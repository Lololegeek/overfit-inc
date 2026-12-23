class_name GadgetShelf
extends Node3D
## Les prototypes des gadgets IA du joueur, posés sur l'étagère du garage avec
## une étiquette à leur nom. Recréés quand la gamme change. Enfant du garage :
## positions dans son repère, gadgets tournés vers la pièce.

## Emplacements libres sur l'étagère (Y = dessus de la planche).
const SLOTS: Array[Vector3] = [
	Vector3(2.66, 1.49, -0.72), Vector3(2.66, 1.49, -0.4), Vector3(2.66, 1.49, -0.08),
	Vector3(2.66, 1.04, -0.72), Vector3(2.66, 1.04, -0.44), Vector3(2.66, 0.58, -0.6),
]
## Étiquette collée sur la tranche de la planche, devant chaque prototype
## (repère du prototype : +Z vers la pièce).
const TAG_AT: Vector3 = Vector3(0, -0.016, 0.178)
## Les prototypes sont un peu plus gros que nature, pour se voir de la pièce.
const DISPLAY_SCALE: float = 1.7
const FACING_YAW: float = -PI * 0.5

var _signature: String = ""


func _init() -> void:
	name = "GadgetShelf"


func sync(company: Company) -> void:
	var settings: GadgetSettings = company.data.consumer.gadgets
	var parts: PackedStringArray = []
	for gadget: Gadget in company.store.gadgets:
		parts.append("%d:%s:%s:%s" % [gadget.id, gadget.name, gadget.form_id, ",".join(gadget.options)])
	var signature: String = "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	for child: Node in get_children():
		child.queue_free()
	var index: int = 0
	for gadget: Gadget in company.store.gadgets:
		var form: GadgetForm = settings.find_form(gadget.form_id)
		if form == null or index >= SLOTS.size():
			continue
		add_child(_display(gadget, form, SLOTS[index]))
		index += 1
	if index > 0:
		add_child(AppShortcut.create(&"bidule", "Voir les gadgets dans Bidule", Vector3(2.66, 1.05, -0.4), Vector3(0.42, 1.1, 0.95)))


func shown() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child.name.begins_with("Gadget_"):
			count += 1
	return count


static func _display(gadget: Gadget, form: GadgetForm, at: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = "Gadget_%d" % gadget.id
	holder.position = at
	holder.rotation.y = FACING_YAW
	var model: Node3D = GadgetModel.build(form.look, form.color, gadget.options)
	model.scale = Vector3.ONE * DISPLAY_SCALE
	holder.add_child(model)
	var tag: Label3D = Label3D.new()
	tag.name = "Tag"
	tag.text = gadget.name
	tag.font_size = 24
	tag.pixel_size = 0.0008
	tag.outline_size = 0
	tag.position = TAG_AT + Vector3(0, 0, 0.002)
	tag.modulate = Color(0.1, 0.1, 0.12)
	var plate: MeshInstance3D = MeshInstance3D.new()
	plate.name = "TagPlate"
	var width: float = gadget.name.length() * tag.font_size * 0.56 * tag.pixel_size + 0.02
	plate.mesh = MeshCache.mesh(&"box", Vector3(width, 0.026, 0.002))
	plate.material_override = MeshCache.material(Color(0.95, 0.93, 0.86))
	plate.position = TAG_AT
	holder.add_child(plate)
	holder.add_child(tag)
	return holder
