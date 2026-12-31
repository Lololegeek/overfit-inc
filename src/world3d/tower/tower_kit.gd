class_name TowerKit
extends RefCounted
## Boîte à outils du Gratte-Cloud : on empile murs, moulures, vitres et néons,
## puis `finish` regroupe le tout en quelques appels de dessin par étage.

const GLASS: Shader = preload("res://src/world3d/tower/tower_glass.gdshader")
const FONT: Font = preload("res://assets/fonts/InterDisplay-Black.otf")

static var _glass: ShaderMaterial = null
static var _neon: StandardMaterial3D = null

var root: Node3D
var _walls: Dictionary[StringName, BoxBatch] = {}
var _solids: Array[Array] = []
var _panes: Array[Array] = []
var _neons: Array[Array] = []
var _rounds: Dictionary[StringName, Array] = {}
var _bright_rounds: Dictionary[StringName, Array] = {}


static func create(node_name: String) -> TowerKit:
	var kit: TowerKit = TowerKit.new()
	kit.root = Node3D.new()
	kit.root.name = node_name
	return kit


## Repère d'une des quatre façades : x le long du mur, y vers le haut, z vers dehors.
static func side(index: int, half_width: float) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, PI * 0.5 * index)
	return Transform3D(turn, turn * Vector3(0, 0, half_width))


## Bloc texturé (SurfaceLibrary).
func wall(kind: StringName, center: Vector3, size: Vector3, tint: Color) -> void:
	if not _walls.has(kind):
		_walls[kind] = BoxBatch.new()
	_walls[kind].add(Transform3D(Basis.IDENTITY, center), size, tint)


func solid(center: Vector3, size: Vector3, color: Color, frame: Transform3D = Transform3D.IDENTITY) -> void:
	_solids.append([frame * Transform3D(Basis.IDENTITY.scaled(size), center), color])


## Boîte colorée tournée librement.
func beam(from: Vector3, to: Vector3, thickness: float, color: Color) -> void:
	var span: Vector3 = to - from
	if span.length() < 0.01:
		return
	var up: Vector3 = Vector3.UP if absf(span.normalized().y) < 0.99 else Vector3.RIGHT
	var turn: Basis = Basis.looking_at(span.normalized(), up)
	_solids.append([Transform3D(turn * Basis.from_scale(Vector3(thickness, thickness, span.length())), (from + to) * 0.5), color])


func pane(center: Vector3, size: Vector3, color: Color, frame: Transform3D = Transform3D.IDENTITY) -> void:
	_panes.append([frame * Transform3D(Basis.IDENTITY.scaled(size), center), color])


## Néon : même éclat jour et nuit.
func neon(center: Vector3, size: Vector3, color: Color, frame: Transform3D = Transform3D.IDENTITY) -> void:
	_neons.append([frame * Transform3D(Basis.IDENTITY.scaled(size), center), color])


## Forme ronde (cylindre, cône, sphère) : `size.x` de diamètre, `size.y` de haut.
## Avec `glow`, elle brille comme un néon.
func shape(kind: StringName, center: Vector3, size: Vector3, color: Color, turn: Basis = Basis.IDENTITY, glow: bool = false) -> void:
	var pile: Dictionary[StringName, Array] = _bright_rounds if glow else _rounds
	if not pile.has(kind):
		pile[kind] = []
	pile[kind].append([Transform3D(turn * Basis.from_scale(Vector3(size.x, size.y, size.x)), center), color])


## Texte plat sur une façade.
func text(content: String, center: Vector3, height: float, color: Color, max_width: float, frame: Transform3D = Transform3D.IDENTITY) -> Label3D:
	var label: Label3D = Label3D.new()
	label.name = "Sign"
	label.text = content
	label.font = FONT
	label.font_size = 96
	label.outline_size = 0
	label.modulate = color
	label.shaded = false
	label.double_sided = false
	var width: float = 0.0
	for line: String in content.split("\n"):
		width = maxf(width, FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	label.pixel_size = minf(height / 96.0, max_width / maxf(width, 1.0))
	label.transform = frame * Transform3D(Basis.IDENTITY, center)
	root.add_child(label, true)
	return label


func finish() -> Node3D:
	for kind: StringName in _walls:
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.name = "Walls_%s" % kind
		instance.mesh = _walls[kind].commit()
		instance.material_override = SurfaceLibrary.vertex_tinted(kind)
		root.add_child(instance)
	if not _solids.is_empty():
		root.add_child(_unshadowed(SkylineBuilder.colored_multimesh("Solids", _solids)))
	if not _panes.is_empty():
		root.add_child(_shiny("Panes", _panes, _glass_material()))
	if not _neons.is_empty():
		root.add_child(_shiny("Neons", _neons, _neon_material()))
	for kind: StringName in _rounds:
		root.add_child(_round("Rounds_%s" % kind, kind, _rounds[kind]))
	for kind: StringName in _bright_rounds:
		var bright: MultiMeshInstance3D = _round("Lights_%s" % kind, kind, _bright_rounds[kind])
		bright.material_override = _neon_material()
		root.add_child(bright)
	return root


## Seuls les gros murs portent une ombre : le reste ne se verrait pas d'en bas,
## et chaque ombre se dessine plusieurs fois sur téléphone.
static func _unshadowed(instance: MultiMeshInstance3D) -> MultiMeshInstance3D:
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _round(node_name: String, kind: StringName, entries: Array) -> MultiMeshInstance3D:
	var typed: Array[Array] = []
	typed.assign(entries)
	return _unshadowed(SkylineBuilder.colored_multimesh(node_name, typed, MeshCache.smooth(kind, Vector3.ONE)))


static func _shiny(node_name: String, entries: Array[Array], material: Material) -> MultiMeshInstance3D:
	var instance: MultiMeshInstance3D = SkylineBuilder.colored_multimesh(node_name, entries)
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _glass_material() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = GLASS
	return _glass


static func _neon_material() -> StandardMaterial3D:
	if _neon == null:
		_neon = StandardMaterial3D.new()
		_neon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_neon.vertex_color_use_as_albedo = true
		_neon.vertex_color_is_srgb = true
		_neon.disable_fog = true
	return _neon
