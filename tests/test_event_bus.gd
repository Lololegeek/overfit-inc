extends GutTest
## L'autoload EventBus doit être disponible pour tous les systèmes.


func test_event_bus_autoload_is_registered() -> void:
	var bus: Node = get_tree().root.get_node_or_null("EventBus")
	assert_not_null(bus, "L'autoload EventBus doit être chargé au démarrage.")
