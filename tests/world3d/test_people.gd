extends GutTest
## Personnages : les allures se lisent, chaque boutique a son vendeur, et un
## personnage construit porte la bonne coiffure et joue son animation.

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func test_people_data_is_valid() -> void:
	assert_true(_world.is_valid(), "\n".join(_world.errors()))
	assert_gte(_world.people.size(), 10, "Il faut des allures variées.")


func test_every_shop_has_someone_behind_the_counter() -> void:
	for building: BuildingDef in _world.street.find_kind(&"shop"):
		assert_false(building.people.is_empty(), "Personne dans %s" % building.id)
		var vendor: PersonDef = building.people[0]
		assert_false(vendor.lines.is_empty(), "Le vendeur de %s doit avoir quelque chose à dire" % building.id)


func test_unknown_look_and_animation_are_reported() -> void:
	var reader: DataReader = DataReader.new()
	var person: PersonDef = PersonDef.from_dict({"look": "fantome", "pos": [0, 0, 0], "anim": "Moonwalk"}, "test", reader)
	_world.people.check([person], "test", reader)
	assert_eq(reader.errors().size(), 2, "\n".join(reader.errors()))


func test_built_person_wears_one_hairstyle_and_plays_its_animation() -> void:
	assert_true(PersonBuilder.exists(&"male"), "Le corps masculin doit être exporté.")
	var look: PersonLook = _world.people.find(&"kevin")
	var person: Node3D = PersonBuilder.build(look, &"Idle_Talking")
	add_child_autofree(person)
	var shown: Array[String] = []
	for node: Node in person.find_children("Hair_*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).visible:
			shown.append(String(node.name))
	shown.sort()
	assert_eq(shown, ["Hair_Beard", "Hair_Buzzed"])
	var player: AnimationPlayer = PersonBuilder.animation_player(person)
	assert_not_null(player)
	assert_eq(player.current_animation, "Idle_Talking")
	assert_eq(player.get_animation(&"Idle_Talking").loop_mode, Animation.LOOP_LINEAR)
	assert_not_null(person.get_node_or_null("Collision"))


func test_shop_interior_places_its_people() -> void:
	var building: BuildingDef = _world.street.find_ref(&"shop", &"kebab_prompt")
	var node: Node3D = BuildingBuilder.build(building, _world.props, _world.people)
	add_child_autofree(node)
	var staff: Node3D = node.get_node("Interior/People")
	assert_eq(staff.find_children("Person_*", "", false, false).size(), building.people.size())
	assert_not_null(staff.find_child("Person_kebab_chef", false, false))
