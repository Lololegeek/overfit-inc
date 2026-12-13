class_name ProductLauncher
extends RefCounted
## Ligne « machine + mise en ligne » d'un produit : choisir la machine, puis
## mettre en ligne, déplacer ou couper. Boutons `<Product>_Launch` et `<Product>_Stop`.


static func build(page: OsAppPage, session: GameSession, product: StringName, online: bool,
		current_machine: StringName, selected: StringName, on_select: Callable) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row(8)
	var prefix: String = String(product).capitalize()
	var picker: OptionButton = MachinePicker.build(session.company, selected)
	picker.name = "%s_Machine" % prefix
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(func(_index: int) -> void: on_select.call(MachinePicker.selected_id(picker)))
	line.add_child(picker)
	var moving: bool = online and selected != current_machine
	var launch: Button = OsStyle.button("Déplacer ici" if moving else "Mettre en ligne", true)
	launch.name = "%s_Launch" % prefix
	launch.visible = not online or moving
	launch.pressed.connect(func() -> void:
		var error: String = session.launch_product(product, MachinePicker.selected_id(picker))
		page.message.emit(error if not error.is_empty() else "En ligne ! Les premiers utilisateurs arrivent ce soir.", not error.is_empty()))
	line.add_child(launch)
	var stop: Button = OsStyle.button("Couper")
	stop.name = "%s_Stop" % prefix
	stop.visible = online
	stop.pressed.connect(func() -> void:
		var error: String = session.stop_product(product)
		page.message.emit(error if not error.is_empty() else "Service coupé. Les utilisateurs attendent (pas longtemps).", not error.is_empty()))
	line.add_child(stop)
	return line
