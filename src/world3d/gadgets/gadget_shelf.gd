class_name GadgetShelf
extends Node3D
## Les prototypes des gadgets IA du joueur, posés sur l'étagère du garage avec
## une étiquette à leur nom. Recréés quand la gamme change. Enfant du garage :
## positions dans son repère, gadgets tournés vers la pièce.

## Emplacements libres sur l'étagère (Y = dessus de la planche).
const SLOTS: Array[Vector3] = [
	Vector3(2.66, 1.49, -0.75), Vector3(2.66, 1.49, -0.42), Vector3(2.66, 1.49, -0.09),
	Vector3(2.66, 1.04, -0.8), Vector3(2.66, 1.04, -0.5), Vector3(2.66, 0.58, -0.6),
]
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


func shown() -> int:
	return get_child_count()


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
	tag.font_size = 28
	tag.pixel_size = 0.0011
	tag.outline_size = 6
	tag.position = Vector3(0, 0.032, 0.085)
	tag.rotation.x = -0.35
	tag.modulate = Color(0.95, 0.95, 0.98)
	holder.add_child(tag)
	return holder
