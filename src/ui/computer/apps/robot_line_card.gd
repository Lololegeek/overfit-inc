class_name RobotLineCard
extends RefCounted
## Carte d'une gamme de robots dans l'atelier : sa flotte, son cerveau, ce
## qu'elle a rapporté, et les boutons pour fabriquer, changer de métier ou
## tout démonter.

const BATCHES: Array[int] = [1, 5, 10]


static func create(session: GameSession, line: RobotLine, on_message: Callable) -> PanelContainer:
	var company: Company = session.company
	var settings: RobotSettings = session.data.robots
	var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
	var job: RobotJob = settings.find_job(line.job_id)
	var model: ModelSpec = company.find_model(line.model_id)
	var quant: Quantization = session.data.quantizations.find(line.quant_id)
	var card: PanelContainer = OsStyle.accent_card(chassis.color if chassis != null else OsStyle.ACCENT)
	card.name = "Line_%d" % line.id
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label("« %s »" % line.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label(chassis.name if chassis != null else "?", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("%s hier" % Money.format_signed(line.last_revenue_cents), OsStyle.SIZE_SMALL,
			OsStyle.SUCCESS if line.last_revenue_cents > 0 else OsStyle.TEXT_MUTED))
	rows.add_child(header)
	var fleet: String = "%d au travail" % line.units
	var leased: int = company.robots.fleet.reserved_on(line.id)
	if leased > 0:
		fleet += " (dont %d loués en commande de flotte)" % leased
	if line.building() > 0:
		fleet += " · %d en fabrication" % line.building()
	if line.lost > 0:
		fleet += " · %d perdus dans la nature" % line.lost
	var quality: float = company.robots.quality_of(company, line)
	rows.add_child(OsStyle.label("%s · %s · cerveau %s (%s), qualité %.0f, réussite %d %%" % [fleet,
			job.name if job != null else "?", model.name if model != null else "disparu",
			quant.label if quant != null else "?", quality, roundi(job.success(quality) * 100.0) if job != null else 0],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var crowd: int = company.robots.units_on_job(line.job_id)
	if job != null and crowd > job.market:
		rows.add_child(OsStyle.label("Le marché « %s » sature : %d robots pour %d places. Changez de métier ou de gamme." % [
				job.name, crowd, job.market], OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	rows.add_child(_actions(session, line, chassis, on_message))
	return card


static func _actions(session: GameSession, line: RobotLine, chassis: RobotChassis, on_message: Callable) -> HBoxContainer:
	var footer: HBoxContainer = OsStyle.row(6)
	if chassis != null and chassis.jobs.size() > 1:
		var jobs: OptionButton = OsStyle.option_button()
		jobs.name = "Job_%d" % line.id
		for job_id: StringName in chassis.jobs:
			jobs.add_item(session.data.robots.find_job(job_id).name)
		jobs.select(chassis.jobs.find(line.job_id))
		jobs.item_selected.connect(func(index: int) -> void:
			var error: String = session.set_robot_job(line.id, chassis.jobs[index])
			on_message.call(error if not error.is_empty() else "« %s » change de métier." % line.name, not error.is_empty()))
		footer.add_child(jobs)
	footer.add_child(OsStyle.spacer())
	for count: int in BATCHES:
		var price: String = Money.format(chassis.price_cents * count) if chassis != null else ""
		var build: Button = OsStyle.button("+%d (%s)" % [count, price], count == 1)
		build.name = "Build_%d_%d" % [line.id, count]
		build.pressed.connect(func() -> void:
			var error: String = session.build_robots(line.id, count)
			on_message.call(error if not error.is_empty() else "Fabrication lancée : %d × « %s »." % [count, line.name], not error.is_empty()))
		footer.add_child(build)
	var scrap: Button = OsStyle.button("Démonter")
	scrap.name = "Scrap_%d" % line.id
	scrap.pressed.connect(func() -> void:
		var error: String = session.scrap_robots(line.id)
		on_message.call(error if not error.is_empty() else "« %s » part en pièces détachées. Il ne vous en veut pas. Enfin, si." % line.name,
				not error.is_empty()))
	footer.add_child(scrap)
	return footer
