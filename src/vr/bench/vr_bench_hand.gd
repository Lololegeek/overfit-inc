class_name VrBenchHand
extends RefCounted
## Ce qu'une main est en train de faire à l'établi.

var job: VrBench.Job = VrBench.Job.NONE
var stage: AssemblyStage = null
var part: AssemblyPart = null
## Emplacement où la pièce est aimantée.
var snap: StringName = &""
var offset: Transform3D = Transform3D.IDENTITY
var start: Transform3D = Transform3D.IDENTITY
var angle: float = 0.0
## Point travaillé (vis, connecteur).
var mount: StringName = &""
var index: int = -1


func clear() -> void:
	job = VrBench.Job.NONE
	part = null
	snap = &""
