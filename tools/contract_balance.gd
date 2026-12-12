extends SceneTree
## Outil d'équilibrage : joue N jours avec le PC de départ en acceptant toutes
## les offres dont le SLA est tenable, et affiche la trésorerie et la réputation.
##
## Usage : godot --headless --path . -s tools/contract_balance.gd -- [jours] [modèle] [quant] [seed]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var days: int = int(args[0]) if args.size() > 0 else 30
	var model: StringName = StringName(args[1]) if args.size() > 1 else &"qwan_2_5_7b"
	var quant: StringName = StringName(args[2]) if args.size() > 2 else &"q4"
	var seed_value: int = int(args[3]) if args.size() > 3 else 1
	var data: GameData = GameData.load_all()
	if not data.is_valid():
		for error: String in data.errors():
			printerr(error)
		quit(1)
		return
	var company: Company = Company.create(data, seed_value)
	company.deploy(Company.HOME_DEPLOYMENT, model, quant)
	company.open_first_day(0)
	print("Jour | Trésorerie | Réputation | Actifs | Offres | Tenables")
	for day: int in days:
		var feasible: int = 0
		for offer: Contract in company.offers():
			if company.predict(offer, Company.HOME_DEPLOYMENT).ok:
				feasible += 1
				company.accept(offer.id, Company.HOME_DEPLOYMENT)
		company.end_day(day, (day + 1) * GameClock.TICKS_PER_DAY)
		print("%4d | %10s | %5.1f %-12s | %6d | %6d | %d" % [day + 1, Money.format(company.ledger.balance_cents()),
				company.reputation.value(), company.reputation.label(), company.active_contracts().size(),
				company.offers().size(), feasible])
	quit()
