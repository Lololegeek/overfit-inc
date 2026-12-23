class_name SavesPage
extends OsAppPage
## Page Sauvegardes : trois emplacements. La partie s'enregistre toute seule
## chaque matin dans l'emplacement actif.


func refresh() -> void:
	OsStyle.clear(self)
	var active: int = _session.active_slot
	add_child(OsStyle.app_hero(OsApps.SAVES, "Parce qu'un pigeon peut toujours débrancher le serveur."))
	var auto_text: String = "Sauvegarde automatique chaque matin dans l'emplacement %d." % active if active > 0 \
			else "Pas de sauvegarde automatique : enregistrez dans un emplacement pour l'activer."
	add_child(OsStyle.label(auto_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var shelf: HFlowContainer = HFlowContainer.new()
	shelf.name = "Slots"
	shelf.add_theme_constant_override("h_separation", 12)
	shelf.add_theme_constant_override("v_separation", 12)
	for slot: int in range(1, SaveSlots.SLOT_COUNT + 1):
		shelf.add_child(_slot_card(slot, slot == active))
	add_child(shelf)


func _slot_card(slot: int, is_active: bool) -> PanelContainer:
	var summary: String = _session.slots.summary(slot, _session.data)
	var tint: Color = OsApps.find(OsApps.SAVES).icon_color
	var card: PanelContainer = OsStyle.accent_card(OsStyle.SUCCESS) if is_active else OsStyle.card()
	card.name = "Slot_%d" % slot
	card.custom_minimum_size = Vector2(320, 0)
	var rows: VBoxContainer = OsStyle.column(10)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row(12)
	header.add_child(OsGlyphBadge.create(&"", OsStyle.SUCCESS if is_active else tint, 56, not summary.is_empty(), str(slot)))
	var titles: VBoxContainer = OsStyle.column(2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = OsStyle.label("Emplacement %d" % slot, OsStyle.SIZE_TITLE, OsStyle.TEXT)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	titles.add_child(title)
	if is_active:
		titles.add_child(UiKit.pill("● partie en cours", OsStyle.SUCCESS, OsStyle.SIZE_TINY))
	elif summary.is_empty():
		titles.add_child(OsStyle.label("Libre", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	header.add_child(titles)
	rows.add_child(header)
	rows.add_child(OsStyle.label(summary if not summary.is_empty() else "Vide.", OsStyle.SIZE_SMALL,
			OsStyle.TEXT if not summary.is_empty() else OsStyle.TEXT_FAINT, true))
	var actions: HFlowContainer = HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	var save: Button = OsStyle.button("Enregistrer ici", true)
	save.name = "Save_%d" % slot
	save.pressed.connect(func() -> void:
		var error: String = _session.save_game(slot)
		message.emit(error if not error.is_empty() else "Partie enregistrée dans l'emplacement %d." % slot, not error.is_empty()))
	actions.add_child(save)
	if not summary.is_empty():
		var load_button: Button = OsStyle.button("Charger")
		load_button.name = "Load_%d" % slot
		load_button.pressed.connect(func() -> void:
			var error: String = _session.load_game(slot)
			message.emit(error if not error.is_empty() else "Partie chargée. Le garage n'a pas bougé.", not error.is_empty()))
		actions.add_child(load_button)
		var delete: Button = OsStyle.button("Supprimer")
		delete.name = "Delete_%d" % slot
		delete.pressed.connect(func() -> void:
			_session.delete_save(slot)
			message.emit("Emplacement %d effacé." % slot, false))
		actions.add_child(delete)
	rows.add_child(actions)
	return card
