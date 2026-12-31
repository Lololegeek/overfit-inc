class_name StreetFollies
extends Node3D
## Les Folies achetées, visibles dehors : ce qui est posé, ce qui flotte, ce qui
## tourne dans le ciel. Enfant de la rue ; ne construit que les nouvelles.

## Ce qu'on lit ou entend en s'approchant de celles qui sont à portée de main.
const TALKS: Dictionary[StringName, Array] = {
	&"wei_hotline": ["Décrocher la cabine", ["Ça sonne. Wei répond par un GIF. On l'entend à travers le combiné, on ne sait pas comment.",
			"« Votre appel est important. » Un silence. « Rou. » Mauvais numéro.", "Une pancarte : « Hors service (la cabine, pas Wei) ». Wei te fait coucou en face."]],
	&"founder_statue": ["Admirer la statue", ["C'est toi, en cartes graphiques fondues. Le nez est une RX 6600. Kévin aimerait la récupérer.",
			"Les ventilateurs tournent quand il y a du vent. La statue mine 0,04 € par an.", "Un pigeon s'est posé dessus. Il a l'air plus à sa place que toi."]],
	&"brussels_lobbyist": ["Lire le guichet du lobbyiste", ["« Absent : en déjeuner de travail. » Le mot est plastifié.",
			"Formulaire B-12 : « Demande de demande ». Il manque le formulaire B-11.", "La plante verte à côté a déjà obtenu deux subventions."]],
}
const AIRSHIP_REACH: Vector2 = Vector2(58.0, 15.0)
const AIRSHIP_SPEED: float = 0.045
const SATELLITE_SPEED: float = 2.5
const SATELLITE_SPAN: float = 130.0

var _props: PropCatalog
var _shown: Dictionary[StringName, Node3D] = {}
var _time: float = 0.0


static func create(props: PropCatalog) -> StreetFollies:
	var follies: StreetFollies = StreetFollies.new()
	follies.name = "Follies"
	follies._props = props
	return follies


func sync(company: Company) -> void:
	for id: StringName in _shown.keys():
		if not company.megaprojects.owns(id):
			_shown[id].queue_free()
			_shown.erase(id)
	for id: StringName in company.megaprojects.owned:
		if _shown.has(id):
			continue
		var node: Node3D = FollyModels.build(id, _props)
		if node == null:
			continue
		if TALKS.has(id):
			var talk: Interactable = SceneKit.interactable(SceneKit.TALK_ACTION, TALKS[id][0], Vector3(0, 1.4, 0), Vector3(2.0, 2.8, 2.0))
			talk.set_meta(SceneKit.LINES_META, PackedStringArray(TALKS[id][1] as Array))
			node.add_child(talk)
			node.add_child(PropBuilder.collision_for(AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, 2.4, 1.2))))
		add_child(node, true)
		_shown[id] = node
	_animate()


func shown() -> Array[StringName]:
	return _shown.keys()


func find(id: StringName) -> Node3D:
	return _shown.get(id)


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _shown.is_empty():
		_time += delta
		_animate()


func _animate() -> void:
	var balloon: Node3D = find(&"buy_pioupiou")
	if balloon != null:
		balloon.position = FollyModels.SPOTS[&"buy_pioupiou"] + Vector3(sin(_time * 0.4) * 0.5, sin(_time * 0.7) * 0.4, 0)
		balloon.rotation.z = sin(_time * 0.5) * 0.05
	var swarm: Node3D = find(&"agent_swarm")
	if swarm != null:
		swarm.position = FollyModels.SPOTS[&"agent_swarm"] + Vector3(sin(_time * 0.13) * 26.0, sin(_time * 0.9) * 0.6, sin(_time * 0.26) * 5.0)
		swarm.rotation.y = _time * 0.5
	var airship: Node3D = find(&"agi_announcement")
	if airship != null:
		var turn: float = _time * AIRSHIP_SPEED + 2.6
		var here: Vector3 = Vector3(cos(turn) * AIRSHIP_REACH.x, sin(_time * 0.3) * 0.8, -sin(turn) * AIRSHIP_REACH.y)
		airship.position = FollyModels.SPOTS[&"agi_announcement"] + here
		var heading: Vector3 = Vector3(-sin(turn) * AIRSHIP_REACH.x, 0, -cos(turn) * AIRSHIP_REACH.y)
		airship.rotation.y = atan2(-heading.z, heading.x)
	var satellites: Node3D = find(&"overlink")
	if satellites != null:
		satellites.position = FollyModels.SPOTS[&"overlink"] + Vector3(fposmod(_time * SATELLITE_SPEED, SATELLITE_SPAN * 2.0) - SATELLITE_SPAN, 0, 0)
