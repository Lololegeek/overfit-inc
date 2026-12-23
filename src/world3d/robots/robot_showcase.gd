class_name RobotShowcase
extends Node3D
## Vitrine des robots du joueur dans le garage : un exemplaire réduit de
## chaque gamme RoboFab posé sur l'établi vert, sur un socle lumineux, avec une
## plaque à son nom et le nombre d'unités au travail, et un écriteau. Rien
## n'apparaît avant la première gamme. Enfant du garage : positions dans son
## repère, robots tournés vers la pièce (-x).

## Dessus de l'établi (centre x, hauteur, et emplacements le long de z ;
## la burette d'huile est vers z = 1,95).
const BENCH_X: float = 2.5
const BENCH_TOP: float = 0.965
const SLOTS_Z: Array[float] = [1.05, 1.45, 1.22]
## Bord avant de l'établi, côté pièce.
const BENCH_FRONT_X: float = 2.17
const DISPLAY_HEIGHT: float = 0.5
const FACING_YAW: float = -PI * 0.5
const GLOW: Color = Color(0.98, 0.7, 0.3)

var _signature: String = ""


func _init() -> void:
	name = "RobotShowcase"


func sync(company: Company) -> void:
	var parts: PackedStringArray = []
	for line: RobotLine in company.robots.lines:
		parts.append("%d:%s:%s:%d" % [line.id, line.name, line.chassis_id, line.units])
	var signature: String = "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if company.robots.lines.is_empty():
		return
	var settings: RobotSettings = company.data.robots
	var shown_lines: Array[RobotLine] = []
	for line: RobotLine in company.robots.lines:
		if settings.find_chassis(line.chassis_id) != null and shown_lines.size() < 2:
			shown_lines.append(line)
	add_child(_sign(company.robots.units_total()))
	add_child(AppShortcut.create(&"robofab", "Voir les robots dans RoboFab", Vector3(BENCH_X, BENCH_TOP + 0.3, 1.25), Vector3(0.6, 0.6, 0.9)))
	for i: int in shown_lines.size():
		var z: float = SLOTS_Z[2] if shown_lines.size() == 1 else SLOTS_Z[i]
		add_child(_display(shown_lines[i], settings.find_chassis(shown_lines[i].chassis_id), z))


func shown() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child.name.begins_with("Robot_"):
			count += 1
	return count


## Écriteau couché sur le bord de l'établi.
static func _sign(units: int) -> Label3D:
	var sign: Label3D = Label3D.new()
	sign.name = "Sign"
	sign.text = "ROBOFAB · %d robot%s au travail" % [units, "s" if units > 1 else ""]
	sign.font_size = 36
	sign.pixel_size = 0.0012
	sign.outline_size = 6
	sign.modulate = GLOW.lightened(0.25)
	sign.rotation = Vector3(0, FACING_YAW, 0)
	sign.position = Vector3(BENCH_FRONT_X - 0.005, BENCH_TOP - 0.06, 1.25)
	return sign


static func _display(line: RobotLine, chassis: RobotChassis, z: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = "Robot_%d" % line.id
	holder.position = Vector3(BENCH_X, BENCH_TOP, z)
	holder.rotation.y = FACING_YAW
	# Socle rond lumineux.
	var base: MeshInstance3D = MeshInstance3D.new()
	base.mesh = MeshCache.smooth(&"cylinder", Vector3(0.3, 0.025, 0.3))
	base.material_override = MeshCache.material(Color(0.16, 0.16, 0.2))
	base.position = Vector3(0, 0.0125, 0)
	holder.add_child(base)
	var rim: MeshInstance3D = MeshInstance3D.new()
	rim.mesh = MeshCache.smooth(&"cylinder", Vector3(0.31, 0.008, 0.31))
	rim.material_override = MeshCache.material(GLOW, 2.0)
	rim.position = Vector3(0, 0.004, 0)
	holder.add_child(rim)
	var model: Node3D = RobotModel.build(chassis.look, chassis.color)
	model.position.y = 0.025
	model.scale = Vector3.ONE * minf(0.6, DISPLAY_HEIGHT / RobotModel.height(chassis.look))
	holder.add_child(model)
	var tag: Label3D = Label3D.new()
	tag.name = "Tag"
	tag.text = "%s · %d" % [line.name, line.units]
	tag.font_size = 28
	tag.pixel_size = 0.0011
	tag.outline_size = 6
	# Devant le socle, au ras de l'établi : les plaques des deux robots ne se chevauchent pas.
	tag.position = Vector3(0, 0.035, 0.24)
	tag.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	holder.add_child(tag)
	return holder
