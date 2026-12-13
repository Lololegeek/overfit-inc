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
	for slot: int in range(1, SaveSlots.SLOT_COUNT + 1):
		add_child(_slot_card(slot, slot == active))


func _slot_card(slot: int, is_active: bool) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Slot_%d" % slot
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label("Emplacement %d" % slot, OsStyle.SIZE_BODY))
	if is_active:
		header.add_child(OsStyle.label("· partie en cours", OsStyle.SIZE_SMALL, OsStyle.SUCCESS))
	rows.add_child(header)
	var summary: String = _session.slots.summary(slot, _session.data)
	rows.add_child(OsStyle.label(summary if not summary.is_empty() else "Vide.", OsStyle.SIZE_SMALL,
			OsStyle.TEXT if not summary.is_empty() else OsStyle.TEXT_FAINT, true))
	var actions: HBoxContainer = OsStyle.row()
	actions.add_child(OsStyle.spacer())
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
