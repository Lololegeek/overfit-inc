class_name BenchTools
extends Node3D
## L'outil qui vient travailler tout seul au bout du curseur : le tournevis
## tourne sur la vis, la seringue de pâte se penche sur le processeur.

const SPIN: float = 14.0
const TUBE_TILT: float = 0.6

var _screwdriver: Node3D
var _tube: Node3D
var _spin: float = 0.0


func _init() -> void:
	name = "Tools"


func _ready() -> void:
	_screwdriver = PartModel.create("workshop/screwdriver")
	_tube = PartModel.create("workshop/paste_tube")
	for tool: Node3D in [_screwdriver, _tube]:
		tool.top_level = true
		tool.visible = false
		add_child(tool)


## Pose l'outil adapté au point (repère du monde), `axis` vers l'extérieur.
func show_at(mount: MountDef, at: Vector3, axis: Vector3, delta: float) -> void:
	_spin += delta * SPIN
	var turn: Basis = Basis(Quaternion(Vector3.UP, axis)) if axis.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	_tube.visible = mount.is_squeezed()
	_screwdriver.visible = not mount.is_squeezed() and AssemblyStage.SCREW_VERBS.has(mount.verb)
	if _tube.visible:
		_tube.global_transform = Transform3D(turn * Basis(Vector3.BACK, TUBE_TILT), at + axis * 0.004)
	elif _screwdriver.visible:
		_screwdriver.global_transform = Transform3D(turn * Basis(Vector3.UP, _spin), at + axis * 0.004)


func put_away() -> void:
	_screwdriver.visible = false
	_tube.visible = false
