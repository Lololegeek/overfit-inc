class_name SignBoard
extends RefCounted
## Panneau de chantier ou d'affichage : une plaque derrière le texte, posée sur
## deux poteaux quand elle ne touche pas le sol. Le texte ne flotte plus en l'air.

const THICKNESS: float = 0.04
const POST_COLOR: Color = Color(0.32, 0.33, 0.35)
const POST_WIDTH: float = 0.06


## Plaque et poteaux, dans le repère du panneau (même position et rotation que le texte).
static func build(sign_def: SignDef) -> Node3D:
	var board: Node3D = Node3D.new()
	board.name = "SignBoard"
	board.position = sign_def.position
	board.rotation_degrees.y = sign_def.rotation_y
	var size: Vector2 = sign_def.panel_size
	board.add_child(_box(Vector3(size.x, size.y, THICKNESS), Vector3(0, 0, -THICKNESS), sign_def.panel_color))
	var bottom: float = sign_def.position.y - size.y * 0.5
	if bottom > 0.05:
		for side: float in [-1.0, 1.0]:
			var post_x: float = side * (size.x * 0.5 - 0.15)
			board.add_child(_box(Vector3(POST_WIDTH, bottom, POST_WIDTH),
					Vector3(post_x, -size.y * 0.5 - bottom * 0.5, -THICKNESS * 2.0), POST_COLOR))
	return board


static func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = at
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	instance.material_override = material
	return instance
