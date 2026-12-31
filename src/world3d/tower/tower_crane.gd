class_name TowerCrane
extends Node3D
## Grue du chantier : une flèche qui tourne sans se presser et un crochet qui
## monte et descend. Elle a un syndicat.

const YELLOW: Color = Color(0.98, 0.76, 0.12)
const MAST: float = 11.0
const JIB: float = 13.0
const SLEW_SPEED: float = 0.12

var _top: Node3D
var _hook: Node3D
var _time: float = 0.0


static func create() -> TowerCrane:
	var crane: TowerCrane = TowerCrane.new()
	crane.name = "Crane"
	var mast: TowerKit = TowerKit.create("Mast")
	_lattice(mast, Vector3.ZERO, Vector3(0, MAST, 0), 1.1, 6)
	mast.finish()
	crane.add_child(mast.root)
	var top: TowerKit = TowerKit.create("Top")
	_lattice(top, Vector3(-4.5, 0.6, 0), Vector3(JIB, 0.6, 0), 0.8, 9)
	top.solid(Vector3(-4.0, -0.1, 0), Vector3(1.6, 1.4, 1.2), Color(0.5, 0.5, 0.53))
	top.solid(Vector3(0.9, -0.4, 0.8), Vector3(1.3, 1.4, 1.1), YELLOW.darkened(0.1))
	top.pane(Vector3(1.3, -0.3, 0.82), Vector3(0.6, 0.9, 1.14), Color(0.7, 0.9, 1.0))
	top.beam(Vector3(0, 3.4, 0), Vector3(JIB * 0.8, 1.0, 0), 0.07, Color(0.2, 0.2, 0.22))
	top.beam(Vector3(0, 3.4, 0), Vector3(-4.2, 1.0, 0), 0.07, Color(0.2, 0.2, 0.22))
	top.beam(Vector3(0, 1.0, 0), Vector3(0, 3.4, 0), 0.3, YELLOW)
	top.neon(Vector3(JIB, 1.1, 0), Vector3.ONE * 0.3, Color(1.0, 0.15, 0.1))
	top.neon(Vector3(0, 3.6, 0), Vector3.ONE * 0.3, Color(1.0, 0.15, 0.1))
	top.finish()
	top.root.position.y = MAST
	crane.add_child(top.root)
	crane._top = top.root
	var hook: TowerKit = TowerKit.create("Hook")
	hook.solid(Vector3(0, 0.5, 0), Vector3(0.06, 1.0, 0.06), Color(0.15, 0.15, 0.17))
	hook.solid(Vector3(0, -0.4, 0), Vector3(2.4, 0.35, 0.9), Color(0.75, 0.42, 0.28))
	hook.finish()
	hook.root.position = Vector3(JIB * 0.7, -4.0, 0)
	top.root.add_child(hook.root)
	crane._hook = hook.root
	return crane


static func _lattice(kit: TowerKit, from: Vector3, to: Vector3, girth: float, bays: int) -> void:
	var along: Vector3 = (to - from).normalized()
	var a: Vector3 = Vector3.UP if absf(along.y) < 0.5 else Vector3.RIGHT
	var b: Vector3 = along.cross(a).normalized()
	var corners: Array[Vector3] = [a + b, a - b, -a - b, -a + b]
	for index: int in 4:
		var offset: Vector3 = corners[index] * girth * 0.5
		kit.beam(from + offset, to + offset, 0.14, YELLOW)
		var next: Vector3 = corners[(index + 1) % 4] * girth * 0.5
		for bay: int in bays:
			kit.beam(from.lerp(to, float(bay) / bays) + offset, from.lerp(to, float(bay + 1) / bays) + next, 0.08, YELLOW.darkened(0.1))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_top.rotation.y = sin(_time * SLEW_SPEED) * 2.2
	_hook.position.y = -5.5 + 3.0 * sin(_time * 0.35)
