class_name PartModel
extends RefCounted
## Une pièce de l'atelier Blender prête à poser : modèle `dossier/nom` de
## assets/models, matières partagées du jeu, peinture à la couleur demandée.

const ROOT: String = "res://assets/models/%s.glb"


static func path(model: String) -> String:
	return ROOT % model


static func exists(model: String) -> bool:
	return not model.is_empty() and ModelCache.exists(path(model))


static func bounds(model: String) -> AABB:
	return ModelCache.bounds(path(model))


## Nouvel exemplaire (les maillages et les matières sont partagés).
static func create(model: String, tint: Color = Color.WHITE) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Model"
	for piece: ModelCache.Piece in ModelCache.pieces(path(model)):
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.mesh = piece.mesh if piece.paint_surfaces.is_empty() else ModelCache.painted_mesh(piece, tint, true)
		instance.transform = piece.transform
		root.add_child(instance)
	return root
