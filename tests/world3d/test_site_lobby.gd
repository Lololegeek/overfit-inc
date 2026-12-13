extends GutTest
## Hall des locaux : on entre à pied par la porte ouverte, la porte du fond
## (E ou simple passage) mène aux bureaux, et seul le joueur la déclenche.

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func test_every_site_has_a_walk_in_lobby() -> void:
	for building: BuildingDef in _world.street.find_kind(&"site"):
		assert_true(FacadeLayout.plan(building).has_open_door(), "%s doit être ouvert" % building.id)
		var root: Node3D = BuildingBuilder.build(building, _world.props, _world.people)
		add_child_autofree(root)
		var door: Interactable = root.get_node_or_null("Door") as Interactable
		assert_not_null(door, "%s : porte des bureaux" % building.id)
		var threshold: WalkThrough = root.get_node_or_null("Threshold") as WalkThrough
		assert_not_null(threshold, "%s : passage à pied" % building.id)
		if door == null or threshold == null:
			continue
		assert_eq(door.action, &"enter_site")
		assert_eq(door.get_meta(BuildingBuilder.REF_META), building.ref)
		assert_eq(threshold.get_meta(BuildingBuilder.REF_META), building.ref)
		# La porte du fond est dans le bâtiment, et le point de sortie dehors.
		var half: float = building.size.z * 0.5
		assert_between(door.position.z, -half, half, building.id)
		assert_lt(threshold.position.z, half - 1.0, "Le passage n'est pas sur le trottoir")


func test_only_the_player_walks_through() -> void:
	var threshold: WalkThrough = WalkThrough.create(&"enter_site", Vector3.ZERO, Vector3.ONE)
	add_child_autofree(threshold)
	watch_signals(EventBus)
	var crate: StaticBody3D = StaticBody3D.new()
	add_child_autofree(crate)
	threshold._on_body_entered(crate)
	assert_signal_not_emitted(EventBus, "interaction_requested")
	# Hors de l'arbre : seul son type compte ici.
	var player: FirstPersonPlayer = autofree(FirstPersonPlayer.new())
	threshold._on_body_entered(player)
	assert_signal_emitted_with_parameters(EventBus, "interaction_requested", [&"enter_site", threshold])
