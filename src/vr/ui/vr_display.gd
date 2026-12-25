class_name VrDisplay
extends Node3D
## L'interface du jeu dans le casque. Tout s'affiche dans un écran virtuel ;
## ici on décide quels morceaux en montrer et où : l'écran entier devant soi
## quand un menu ou le PC est ouvert, sinon seulement ce qui compte (les
## messages, l'étape du prologue), qui suit le regard en douceur.

## Peu de pixels sur un grand écran : une lettre doit couvrir assez de points du
## casque pour se lire (une petite ligne fait 1,2° de haut, un degré au minimum).
const CANVAS: Vector2i = Vector2i(1120, 630)
const SHARPNESS: float = 1.72
## À portée de doigt, et devant la lampe qui pend au-dessus du bureau.
const PANEL_DISTANCE: float = 0.62
const PANEL_DROP: float = -0.07
const PANEL_PIXEL: float = 0.00085
## Un menu oublié derrière soi revient devant.
const PANEL_LOST: float = 2.2
const NOTE_PIXEL: float = 0.0016
const NOTE_DISTANCE: float = 1.05
const NOTES_LOW: float = -0.36
const NOTES_HIGH: float = 0.12
const FOLLOW: float = 3.5
## Écart de regard (radians) toléré avant que les messages ne suivent.
const LAZY: float = 0.45

var canvas: SubViewport = SubViewport.new()
var panel: VrScreen
var toasts: VrScreen
var step: VrScreen
var watch: VrWatch = VrWatch.new()
var keyboard: VrKeyboard = VrKeyboard.new()
## Écrans confiés au casque autonome, pour un texte net.
var glasses: Array[VrGlass] = []
## Hauteur des messages par rapport aux yeux ; l'établi les fait monter pour ne
## pas couvrir la fiche de montage.
var notes_height: float = NOTES_LOW
var _rig: VrRig
var _layers: Array[CanvasLayer] = []
var _hud: GameHud = null
var _prologue: PrologueCard = null
var _heading: float = 0.0
var _frame: int = 0


func setup(rig: VrRig) -> void:
	name = "Display"
	_rig = rig
	canvas.name = "Canvas"
	canvas.size = Vector2i(Vector2(CANVAS) * SHARPNESS)
	canvas.size_2d_override = CANVAS
	canvas.size_2d_override_stretch = true
	canvas.transparent_bg = true
	# Le jeu en 3D est dessiné par le casque : l'écran virtuel n'a que l'interface.
	canvas.disable_3d = true
	canvas.own_world_3d = false
	canvas.handle_input_locally = true
	canvas.gui_embed_subwindows = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	panel = _screen(Rect2(Vector2.ZERO, Vector2(CANVAS)), PANEL_PIXEL, 10)
	panel.name = "Panel"
	toasts = _screen(Rect2(0, 0, 100, 100), NOTE_PIXEL, 12)
	toasts.name = "Toasts"
	step = _screen(Rect2(0, 0, 100, 100), NOTE_PIXEL, 11)
	step.name = "Step"
	add_child(watch)
	keyboard.setup(canvas)
	add_child(keyboard)


func _ready() -> void:
	# Relié à un ordinateur, l'image du jeu est assez fine pour s'en passer.
	if _rig.head is XRCamera3D and not VrMode.tethered and VrGlass.is_possible():
		glasses = [VrGlass.create(_rig, panel, -2), VrGlass.create(_rig, watch.screen, -1)]
		for glass: VrGlass in glasses:
			add_child(glass)


## Un texte est sous les yeux : ce n'est pas le moment de flouter les bords.
func is_reading() -> bool:
	return panel.visible or watch.screen.visible


## Relève les couches d'affichage de la scène qui vient d'entrer.
func scan(scene: Node) -> void:
	_layers.clear()
	_hud = null
	_prologue = null
	for node: Node in scene.find_children("*", "CanvasLayer", true, false):
		if node is GameHud:
			_hud = node as GameHud
		elif node is PrologueCard:
			_prologue = node as PrologueCard
		elif not node is BenchHud:
			_layers.append(node as CanvasLayer)


## Un menu, le PC, une boutique : quelque chose attend une réponse.
func is_modal() -> bool:
	for layer: CanvasLayer in _layers:
		if is_instance_valid(layer) and layer.visible:
			return true
	return false


func hud() -> GameHud:
	return _hud if is_instance_valid(_hud) else null


## Écrans touchables en ce moment.
func touchable() -> Array[VrScreen]:
	var result: Array[VrScreen] = []
	for screen: VrScreen in [watch.screen, keyboard.screen, panel, step]:
		if screen.visible:
			result.append(screen)
	return result


## Remet l'écran devant les yeux.
func bring_panel() -> void:
	var reach: float = PANEL_DISTANCE
	var ahead: Transform3D = _rig.in_front(reach, PANEL_DROP)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_rig.head.global_position, ahead.origin - ahead.basis.z * 0.1, 1)
	if _rig.player != null:
		query.exclude = [_rig.player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		reach = clampf(_rig.head.global_position.distance_to(hit["position"]) - 0.08, 0.42, PANEL_DISTANCE)
	panel.global_transform = _rig.in_front(reach, PANEL_DROP)
	panel.scale = Vector3.ONE * (reach / PANEL_DISTANCE)


func advance(delta: float) -> void:
	var modal: bool = is_modal()
	if modal and (not panel.visible or panel.global_position.distance_to(_rig.head.global_position) > PANEL_LOST):
		bring_panel()
	panel.visible = modal
	keyboard.follow(panel)
	_follow_gaze(delta)
	_show_note(toasts, hud().toasts() if hud() != null and hud().visible and hud().toasts().get_child_count() > 0 else null, modal, 0.0, notes_height)
	_show_note(step, _prologue.panel() if is_instance_valid(_prologue) and _prologue.visible else null, modal, 0.42, 0.02)
	watch.follow(_rig.other_hand(), _rig.head.global_position, delta)
	_rig.blackout.wanted = hud().darkness() if hud() != null else 0.0
	# Sans menu, l'image de l'interface change peu : une image sur quatre suffit.
	_frame += 1
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS if modal or panel.is_pressed() or _frame % 4 == 0 \
			else SubViewport.UPDATE_DISABLED
	for glass: VrGlass in glasses:
		glass.advance()


## Montre un élément de l'interface seul dans l'espace, à `turn` radians du regard.
func _show_note(note: VrScreen, control: Control, modal: bool, turn: float, height: float) -> void:
	note.visible = control != null and not modal
	if not note.visible:
		return
	var rect: Rect2 = _content(control).grow(6.0).intersection(Rect2(Vector2.ZERO, Vector2(CANVAS)))
	note.show_region(rect)
	var facing: Basis = Basis(Vector3.UP, _heading + turn)
	note.global_transform = Transform3D(facing, _rig.head.global_position + facing * Vector3(0.0, height, -NOTE_DISTANCE))


## Les messages sont au milieu d'une colonne très large : on cadre les cartes.
static func _content(control: Control) -> Rect2:
	if not control is HudToasts:
		return control.get_global_rect()
	var box: Rect2 = Rect2()
	for child: Node in control.get_children():
		var card: Rect2 = (child as Control).get_global_rect()
		box = card if box.size == Vector2.ZERO else box.merge(card)
	return box


func _follow_gaze(delta: float) -> void:
	var gap: float = angle_difference(_heading, _rig.yaw())
	if absf(gap) > LAZY:
		_heading += (gap - signf(gap) * LAZY * 0.4) * minf(1.0, FOLLOW * delta)


func _screen(shown: Rect2, pixel: float, priority: int) -> VrScreen:
	var screen: VrScreen = VrScreen.create(canvas, shown, pixel)
	screen.set_priority(priority)
	screen.visible = false
	add_child(screen)
	screen.top_level = true
	return screen
