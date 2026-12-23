class_name AssistantCard
extends RefCounted
## Carte d'un assistant dans Persona : son caractère, ses talents, sa machine,
## ses abonnés et sa recette, avec les réglages de prix et de mise en ligne.


static func create(session: GameSession, assistant: ConsumerAssistant, on_message: Callable) -> PanelContainer:
	var settings: AssistantSettings = session.data.consumer.assistants
	var company: Company = session.company
	var persona: AssistantPersona = settings.find_persona(assistant.persona_id)
	var deployment: Deployment = company.find_deployment(assistant.deployment_id)
	var ok: bool = assistant.online and assistant.last_status == "En ligne"
	var color: Color = OsStyle.SUCCESS if ok else (OsStyle.WARNING if assistant.online else OsStyle.TEXT_FAINT)
	var card: PanelContainer = OsStyle.accent_card(color)
	card.name = "Assistant_%d" % assistant.id
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(assistant.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label(persona.name if persona != null else "?", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label(assistant.last_status, OsStyle.SIZE_SMALL, color))
	rows.add_child(header)
	var skill_names: PackedStringArray = []
	for skill_id: StringName in assistant.skills:
		var skill: AssistantSkill = settings.find_skill(skill_id)
		if skill != null:
			skill_names.append(skill.name.to_lower())
	rows.add_child(OsStyle.label("%d abonnés (+%d / −%d hier) · recette d'hier %s · talents : %s · sur %s" % [
			roundi(assistant.users), assistant.last_signups, assistant.last_departures,
			Money.format(assistant.last_revenue_cents), ", ".join(skill_names) if not skill_names.is_empty() else "aucun",
			deployment.name if deployment != null else "machine disparue"], OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	if assistant.incidents > 0:
		rows.add_child(OsStyle.label("%d bêtise%s au compteur" % [assistant.incidents, "s" if assistant.incidents > 1 else ""],
				OsStyle.SIZE_SMALL, OsStyle.WARNING))
	var footer: HBoxContainer = OsStyle.row(6)
	var prices: OptionButton = OsStyle.option_button()
	prices.name = "Price_%d" % assistant.id
	for price: int in settings.price_steps_cents:
		prices.add_item("%s / mois" % Money.format(price))
		if price == assistant.price_cents:
			prices.select(prices.item_count - 1)
	prices.item_selected.connect(func(index: int) -> void:
		var price: int = settings.price_steps_cents[index]
		var error: String = session.set_assistant_price(assistant.id, price)
		on_message.call(error if not error.is_empty() else "« %s » passe à %s par mois." % [assistant.name, Money.format(price)],
				not error.is_empty()))
	footer.add_child(prices)
	if assistant.last_fair_cents > 0.0:
		footer.add_child(OsStyle.label("juste ≈ %s" % Money.format(roundi(assistant.last_fair_cents)), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	footer.add_child(OsStyle.spacer())
	var toggle: Button = OsStyle.button("Mettre hors ligne" if assistant.online else "Remettre en ligne", not assistant.online)
	toggle.name = "Toggle_%d" % assistant.id
	toggle.pressed.connect(func() -> void:
		var error: String = session.set_assistant_online(assistant.id, not assistant.online)
		on_message.call(error if not error.is_empty() else ("« %s » est hors ligne." % assistant.name if not assistant.online
				else "« %s » est de retour." % assistant.name), not error.is_empty()))
	footer.add_child(toggle)
	var remove: Button = OsStyle.button("Arrêter")
	remove.name = "Remove_%d" % assistant.id
	remove.pressed.connect(func() -> void:
		var error: String = session.remove_assistant(assistant.id)
		on_message.call(error if not error.is_empty() else "« %s » s'éteint. Ses abonnés lui écrivent des poèmes d'adieu." % assistant.name,
				not error.is_empty()))
	footer.add_child(remove)
	rows.add_child(footer)
	return card
