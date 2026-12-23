class_name AppShortcut
extends RefCounted
## Raccourci du garage vers une appli du PC : viser l'objet (vitrine des
## robots, écran de bord, télé, étagère des gadgets) et appuyer sur Interagir
## assoit le joueur au bureau avec l'appli ouverte.

const ACTION: StringName = &"open_app"
const APP_META: StringName = &"app_id"


## Zone visable de `size` (repère du parent), centrée sur `at`.
static func create(app_id: StringName, prompt: String, at: Vector3, size: Vector3) -> Interactable:
	var area: Interactable = Interactable.new()
	area.name = "Shortcut_%s" % app_id
	area.action = ACTION
	area.prompt = prompt
	area.position = at
	area.set_meta(APP_META, app_id)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	return area


static func app_of(source: Node) -> StringName:
	return source.get_meta(APP_META, &"") if source != null else &""
