class_name TowerOptionCard
extends RefCounted
## Carte d'un aménagement du Gratte-Cloud : ce que c'est, ce que ça donne, ce
## que ça coûte, et le bouton pour lancer les travaux.


static func create(session: GameSession, index: int, option: TowerOptionDef, on_message: Callable) -> PanelContainer:
	var company: Company = session.company
	var tower: Tower = company.tower
	var current: bool = index < tower.height() and tower.floors[index] == option.id
	var in_works: bool = tower.site_floor == index and tower.site_option == option.id
	var card: PanelContainer = OsStyle.accent_card(option.color)
	card.name = "Option_%s" % option.id
	var rows: VBoxContainer = OsStyle.column(7)
	card.add_child(rows)
	var title: Label = OsStyle.label(option.name, OsStyle.SIZE_BODY + 1, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(title)
	rows.add_child(OsStyle.label(option.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(EffectPills.flow(option.effects))
	if current and not in_works:
		var badge: PanelContainer = UiKit.pill("★ En place", OsStyle.WARNING, OsStyle.SIZE_SMALL)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		rows.add_child(badge)
		return card
	if in_works:
		rows.add_child(OsStyle.label("En travaux.", OsStyle.SIZE_SMALL, OsStyle.WARNING))
		return card
	rows.add_child(_buy_row(session, index, option, on_message))
	return card


static func _buy_row(session: GameSession, index: int, option: TowerOptionDef, on_message: Callable) -> HBoxContainer:
	var company: Company = session.company
	var tower: Tower = company.tower
	var refit: bool = index < tower.height()
	var footer: HBoxContainer = OsStyle.row(10)
	var price: Label = OsStyle.label(Money.format(tower.price_cents(session.data.tower, index)), OsStyle.SIZE_BODY + 3, OsStyle.WARNING)
	price.add_theme_font_override("font", UiKit.FONT_BLACK)
	footer.add_child(price)
	footer.add_child(OsStyle.spacer())
	var error: String = tower.blocker(company, index, option.id)
	var build: Button = OsStyle.button("Tout casser et refaire" if refit else "Construire", error.is_empty(), option.color)
	build.name = "Build_%s" % option.id
	build.disabled = index > tower.height() or tower.is_building()
	build.tooltip_text = error
	build.pressed.connect(func() -> void:
		var refused: String = session.build_tower_floor(index, option.id)
		on_message.call(refused if not refused.is_empty() else "Le chantier démarre : « %s ». Casque obligatoire, même sur Zoom." % option.name,
				not refused.is_empty()))
	footer.add_child(build)
	return footer
