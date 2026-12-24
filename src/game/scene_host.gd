class_name SceneHost
extends RefCounted
## Change de scène là où elle se trouve. Sur ordinateur, c'est la racine de
## l'arbre ; en VR, le jeu vit dans l'écran virtuel, et Godot ne sait pas
## remplacer une « scène courante » qui n'est pas sous la racine.


## Met `next` à la place de `old`.
static func swap(old: Node, next: Node) -> void:
	var tree: SceneTree = old.get_tree()
	var parent: Node = old.get_parent()
	parent.add_child(next)
	if parent == tree.root:
		tree.current_scene = next
	old.queue_free()


## Relance la scène à zéro.
static func restart(scene: Node) -> void:
	var tree: SceneTree = scene.get_tree()
	if tree.current_scene == scene:
		tree.reload_current_scene()
		return
	var fresh: PackedScene = load(scene.scene_file_path) as PackedScene
	var parent: Node = scene.get_parent()
	# Pas deux jeux à la fois : l'ancien sort de l'arbre avant que le nouveau y entre.
	(func() -> void:
		parent.remove_child(scene)
		scene.queue_free()
		parent.add_child(fresh.instantiate())).call_deferred()
