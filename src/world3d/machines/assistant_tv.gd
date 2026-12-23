class_name AssistantTv
extends Node3D
## La vieille télé du garage affiche le visage du premier assistant IA vendu
## au public (le même que dans Persona), avec son nom. Éteinte (vert d'origine)
## tant qu'aucun assistant n'est lancé. Enfant du garage, posé comme la télé.

## Pose de la télé dans le garage (comme `OldTv` de garage.tscn).
const TV_POSITION: Vector3 = Vector3(-1.75, 0.68, -3.28)
const TV_YAW: float = 0.1
## Écran de la télé, dans le repère de la télé.
const SCREEN_CENTER: Vector3 = Vector3(-0.085, 0.235, 0.214)
const SCREEN_SIZE: Vector2 = Vector2(0.31, 0.25)
const PIXELS: Vector2i = Vector2i(310, 250)
const BACKGROUND: Color = Color(0.03, 0.06, 0.06)

var _signature: String = ""
var _viewport: SubViewport
var _avatar: AssistantAvatar
var _screen: MeshInstance3D


func _init() -> void:
	name = "AssistantTv"
	position = TV_POSITION
	rotation.y = TV_YAW


func sync(company: Company) -> void:
	var assistant: ConsumerAssistant = shown_assistant(company)
	var signature: String = "" if assistant == null else "%d:%s:%s:%d" % [assistant.id, assistant.name, assistant.persona_id, assistant.skills.size()]
	if signature == _signature:
		return
	_signature = signature
	if assistant == null:
		_clear()
		return
	if _viewport == null:
		_build()
	_avatar.show_persona(assistant.persona_id, assistant.skills.size(), assistant.name)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## L'assistant à l'écran : le premier en ligne, sinon le premier lancé.
static func shown_assistant(company: Company) -> ConsumerAssistant:
	for assistant: ConsumerAssistant in company.store.assistants:
		if assistant.online:
			return assistant
	return company.store.assistants[0] if not company.store.assistants.is_empty() else null


func is_on() -> bool:
	return _screen != null


func shown_name() -> String:
	return _avatar.assistant_name if _avatar != null else ""


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "Screen"
	_viewport.size = PIXELS
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport.add_child(background)
	_avatar = AssistantAvatar.create()
	_avatar.position = Vector2((PIXELS.x - 240) * 0.5, 0)
	_avatar.size = Vector2(240, PIXELS.y)
	_viewport.add_child(_avatar)
	_screen = MeshInstance3D.new()
	_screen.name = "Face"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SCREEN_SIZE
	_screen.mesh = quad
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _viewport.get_texture()
	_screen.material_override = material
	_screen.position = SCREEN_CENTER
	add_child(_screen)
	add_child(AppShortcut.create(&"persona", "Voir l'assistant dans Persona", Vector3(0, 0.23, 0.05), Vector3(0.62, 0.48, 0.42)))


func _clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_viewport = null
	_avatar = null
	_screen = null
