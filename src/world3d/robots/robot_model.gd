class_name RobotModel
extends RefCounted
## Corps 3D d'un robot fini, remonté d'après le même plan que l'établi
## (data/blueprints.json) : mêmes pièces, mêmes places. Les pièces fixes sont
## fusionnées par matière ; celles qui bougent gardent leur nœud, nommé par
## leur articulation (Rotor, LegL, LegR, ArmL, ArmR, Arm).

const STATIC: String = "Static"
## Les robots vus de loin passent plus tôt à leurs versions simplifiées.
const LIGHT_LOD_BIAS: float = 0.35

static var _paints: Dictionary[String, StandardMaterial3D] = {}
## Maillages fusionnés, par allure, couleur et articulation.
static var _merged: Dictionary[String, ArrayMesh] = {}
static var _plans: WorkshopSettings = null


## Ensemble de pièces solidaires : tout ce qui suit la même articulation.
class Group:
	var node: MeshInstance3D
	## Repère de l'articulation dans le corps.
	var origin: Transform3D
	var models: PackedStringArray = []
	var places: Array[Transform3D] = []


## `light` : version allégée pour les robots vus de loin (la rue, le téléphone).
static func build(look: StringName, color: Color, light: bool = false) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "RobotBody"
	var plan: BlueprintDef = plan_of(look)
	if plan == null:
		push_error("Aucun plan de robot pour « %s »." % look)
		return root
	var scale: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * plan.size), Vector3.ZERO)
	var fixed: Group = _group(STATIC, root, Transform3D.IDENTITY)
	fixed.models.append(plan.base_model)
	fixed.places.append(scale * Transform3D(Basis.IDENTITY, plan.base_position))
	var groups: Array[Group] = [fixed]
	var owners: Dictionary[StringName, Group] = {}
	var places: Dictionary[StringName, Transform3D] = {}
	for mount: MountDef in plan.mounts():
		if mount.inside:
			continue
		var group: Group = owners.get(mount.parent, fixed)
		var place: Transform3D = places.get(mount.parent, scale) * mount.transform()
		if not mount.joint.is_empty():
			group = _group(String(mount.joint), group.node, Transform3D(Basis.IDENTITY, place.origin), group.origin)
			groups.append(group)
		owners[mount.id] = group
		places[mount.id] = place
		group.models.append(mount.model)
		group.places.append(group.origin.affine_inverse() * place)
	for i: int in groups.size():
		var key: String = "%s:%s:%d" % [look, color.to_html(), i]
		if not _merged.has(key):
			_merged[key] = _merge(groups[i], color)
		groups[i].node.mesh = _merged[key]
		groups[i].node.lod_bias = LIGHT_LOD_BIAS if light else 1.0
	return root


static func plan_of(look: StringName) -> BlueprintDef:
	if _plans == null:
		_plans = WorkshopSettings.load_file(DataReader.new())
	return _plans.blueprint_for_look(look)


static func _group(group_name: String, parent: Node3D, origin: Transform3D, above: Transform3D = Transform3D.IDENTITY) -> Group:
	var group: Group = Group.new()
	group.origin = origin
	group.node = MeshInstance3D.new()
	group.node.name = group_name
	group.node.transform = above.affine_inverse() * origin
	# Un bras fixé au corps n'est pas l'enfant du maillage fixe, mais du corps.
	if parent.name == STATIC:
		parent = parent.get_parent() as Node3D
	parent.add_child(group.node, true)
	return group


## Un maillage par ensemble, une surface par matière, avec ses niveaux de détail.
static func _merge(group: Group, color: Color) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for i: int in group.models.size():
		for piece: ModelCache.Piece in ModelCache.pieces(PartModel.path(group.models[i])):
			var mesh: Mesh = piece.mesh if piece.paint_surfaces.is_empty() else ModelCache.painted_mesh(piece, color, true)
			for surface: int in mesh.get_surface_count():
				var material: Material = mesh.surface_get_material(surface)
				if not tools.has(material):
					tools[material] = SurfaceTool.new()
					tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].append_from(mesh, surface, group.places[i] * piece.transform)
	var importer: ImporterMesh = ImporterMesh.new()
	for material: Material in tools:
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tools[material].commit_to_arrays(), [], {}, material)
	importer.generate_lods(25.0, 60.0, [])
	return importer.get_mesh()


## Rayon où une main le touche.
static func radius(look: StringName) -> float:
	return 0.7 if look == &"mecha" else 0.35


## Hauteur de la tête (où placer la bulle de parole).
static func height(look: StringName) -> float:
	match look:
		&"wheels":
			return 0.6
		&"drone":
			return 0.6
		&"legs":
			return 1.1
		&"arm":
			return 1.75
		&"humanoid":
			return 2.0
		&"mecha":
			return 3.6
	return 1.0


## Peinture brillante de carrosserie, partagée par couleur.
static func paint(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _paints.has(key):
		return _paints[key]
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.metallic = 0.35
	paint.roughness = 0.32
	_paints[key] = paint
	return paint
