class_name TowerPage
extends OsAppPage
## Page Gratte-Cloud : la tour en coupe à gauche, les aménagements possibles de
## l'étage choisi à droite. Un seul aménagement par étage : c'est là que
## l'argent des levées trouve enfin quelque chose à faire.

const COLOR: Color = Color(0.42, 0.78, 0.98)

## Étage affiché (-1 : le prochain à construire).
var _picked: int = -1


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: TowerSettings = _session.data.tower
	var tower: Tower = company.tower
	var index: int = shown_floor()
	var tiles: Array[Control] = [
		OsStyle.stat_tile("étages", "%d / %d" % [tower.height(), settings.size()], COLOR),
		OsStyle.stat_tile("trésorerie", Money.format(company.ledger.balance_cents()), OsStyle.WARNING),
	]
	add_child(OsStyle.app_hero(OsApps.GRATTE_CLOUD, "Votre siège, étage par étage, juste derrière le square. À chaque étage un seul choix, et des voisins à supporter.", tiles))
	var layout: HBoxContainer = OsStyle.row(18)
	add_child(layout)
	var art: TowerArt = TowerArt.create(settings, tower, index)
	art.floor_picked.connect(func(floor_index: int) -> void:
		_picked = floor_index
		refresh.call_deferred())
	layout.add_child(art)
	var side: VBoxContainer = OsStyle.column(10)
	side.name = "Side"
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(side)
	if tower.is_building():
		side.add_child(_site_card(settings, tower))
	_fill_floor(side, settings.floors[index], index)


## Étage détaillé à droite : celui qu'on a cliqué, sinon le prochain à bâtir.
func shown_floor() -> int:
	var size_max: int = _session.data.tower.size() - 1
	return clampi(_picked if _picked >= 0 else _session.company.tower.height(), 0, size_max)


func _fill_floor(side: VBoxContainer, floor_def: TowerFloorDef, index: int) -> void:
	var company: Company = _session.company
	side.add_child(OsStyle.section(floor_def.title))
	var hint: String = "%d jours de chantier. Vous pourrez changer d'avis plus tard, à moitié prix." % floor_def.build_days
	if index < company.tower.height():
		hint = "Cet étage est fini. Le refaire coûte la moitié de son prix, et il reste fermé %d jours." % _session.data.tower.refit_days
	elif floor_def.min_tier > company.tier.index:
		hint = "Il faut le palier « %s » pour monter aussi haut." % _session.data.tiers.at(floor_def.min_tier).name
	elif index > company.tower.height():
		hint = "Finissez d'abord l'étage du dessous. La gravité y tient beaucoup."
	side.add_child(OsStyle.label(hint, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	for option: TowerOptionDef in floor_def.options:
		side.add_child(TowerOptionCard.create(_session, index, option, func(text: String, is_error: bool) -> void:
			if not is_error:
				_picked = -1
			message.emit(text, is_error)))


func _site_card(settings: TowerSettings, tower: Tower) -> PanelContainer:
	var floor_def: TowerFloorDef = settings.floors[tower.site_floor]
	var option: TowerOptionDef = floor_def.find(tower.site_option)
	var total: int = settings.refit_days if tower.site_floor < tower.height() else floor_def.build_days
	var left: int = maxi(0, tower.site_ready_day - _session.time.clock.day())
	var card: PanelContainer = OsStyle.accent_card(OsStyle.WARNING)
	card.name = "Site"
	card.add_child(OsMeter.create("Chantier : %s, « %s »" % [floor_def.title.to_lower(), option.name],
			"encore %d jour%s" % [left, "s" if left > 1 else ""], 1.0 - float(left) / float(maxi(total, 1)), OsStyle.WARNING))
	return card
