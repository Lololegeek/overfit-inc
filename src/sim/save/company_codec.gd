class_name CompanyCodec
extends RefCounted
## Entreprise complète ⇄ dictionnaire de sauvegarde : trésorerie, réputation,
## machines, contrats, prêts, faillite, palier, marché, événements, mails, labo
## et matériel possédé.


static func encode(company: Company) -> Dictionary:
	var contracts: Array[Dictionary] = []
	for contract: Contract in company._contracts:
		contracts.append(ContractCodec.encode(contract))
	var deployments: Array[Dictionary] = []
	for deployment: Deployment in company._deployments:
		deployments.append(DeploymentCodec.encode(deployment))
	var loans: Array[Dictionary] = []
	for loan: Loan in company.loans.loans():
		loans.append({"offer_id": String(loan.offer_id), "remaining_cents": loan.remaining_cents})
	return {
		"ledger": company.ledger.to_dict(),
		"reputation": company.reputation.to_dict(),
		"rng": company.rng.to_dict(),
		"mail_rng": company.mail_rng.to_dict(),
		"next_contract_id": company._next_contract_id,
		"next_rental_number": company._next_rental_number,
		"contracts": contracts,
		"deployments": deployments,
		"loans": loans,
		"bankruptcy": {"days_in_red": company.bankruptcy.days_in_red, "bankrupt": company.bankruptcy.is_bankrupt()},
		"tier": company.tier.index,
		"market": MarketCodec.encode(company.market),
		"events": EventCodec.encode(company.events),
		"mailbox": MailCodec.encode(company.mailbox),
		"stats": company.stats.to_dict(),
		"goals": company.goals.to_dict(),
		"lab": LabCodec.encode(company.lab),
		"sandbox": company.sandbox,
		"infra": company.infra.to_dict(),
		"staff": company.staff.to_dict(),
		"saga": company.saga.to_dict(),
		"prologue": company.prologue.to_dict(),
		"acquisitions": company.acquisitions.to_dict(),
		"challenges": company.challenges.to_dict(),
		"funding": company.funding.to_dict(),
		"street": company.street.to_dict(),
		"products": company.products.to_dict(),
		"robots": company.robots.to_dict(),
		"workshop": company.workshop.to_dict(),
		"agents": company.agents.to_dict(),
		"store": company.store.to_dict(),
		"tower": company.tower.to_dict(),
		"megaprojects": company.megaprojects.to_dict(),
		"achievements": company.achievements.to_dict(),
		"feed": company.feed.to_dict(),
	}


static func decode(data: Dictionary, game_data: GameData) -> Company:
	var company: Company = Company.create(game_data, 0)
	company.ledger = Ledger.from_dict(SaveRead.dict(data, "ledger"))
	company.reputation = Reputation.from_dict(SaveRead.dict(data, "reputation"))
	company.sandbox = SaveRead.bool_of(data, "sandbox")
	company.rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	company.mail_rng = RngService.from_dict(SaveRead.dict(data, "mail_rng"))
	company._next_contract_id = SaveRead.int_of(data, "next_contract_id", 1)
	company._next_rental_number = SaveRead.int_of(data, "next_rental_number", 1)
	company._contracts.clear()
	for raw: Dictionary in SaveRead.dicts(data, "contracts"):
		company._contracts.append(ContractCodec.decode(raw))
	var deployments: Array[Deployment] = []
	for raw: Dictionary in SaveRead.dicts(data, "deployments"):
		var deployment: Deployment = DeploymentCodec.decode(raw, game_data.gpus)
		if deployment != null:
			if deployment.id == Company.HOME_DEPLOYMENT and deployment.site_id.is_empty():
				deployment.site_id = game_data.infra.home_site().id
			deployments.append(deployment)
	if not deployments.is_empty():
		company._deployments = deployments
	company.loans = LoanBook.new()
	for raw: Dictionary in SaveRead.dicts(data, "loans"):
		var offer: LoanOffer = game_data.loans.find(SaveRead.id(raw, "offer_id"))
		if offer != null:
			var loan: Loan = Loan.new(offer)
			loan.remaining_cents = SaveRead.int_of(raw, "remaining_cents", loan.remaining_cents)
			company.loans._loans.append(loan)
	var bankruptcy: Dictionary = SaveRead.dict(data, "bankruptcy")
	company.bankruptcy.days_in_red = SaveRead.int_of(bankruptcy, "days_in_red")
	company.bankruptcy._bankrupt = SaveRead.bool_of(bankruptcy, "bankrupt")
	company.tier.index = clampi(SaveRead.int_of(data, "tier"), 0, game_data.tiers.size() - 1)
	MarketCodec.decode_into(company.market, SaveRead.dict(data, "market"), game_data.competitors)
	EventCodec.decode_into(company.events, SaveRead.dict(data, "events"), game_data.events)
	company.mailbox = MailCodec.decode(SaveRead.dict(data, "mailbox"))
	company.stats = CompanyStats.from_dict(SaveRead.dict(data, "stats"))
	company.goals = GoalTracker.from_dict(SaveRead.dict(data, "goals"))
	LabCodec.decode_into(company.lab, SaveRead.dict(data, "lab"))
	company.infra.load_dict(SaveRead.dict(data, "infra"))
	if data.has("staff"):
		company.staff.load_dict(SaveRead.dict(data, "staff"))
	company.saga.load_dict(SaveRead.dict(data, "saga"))
	company.prologue.load_dict(SaveRead.dict(data, "prologue"))
	if data.has("challenges"):
		company.challenges.load_dict(SaveRead.dict(data, "challenges"))
	if data.has("acquisitions"):
		company.acquisitions.load_dict(SaveRead.dict(data, "acquisitions"))
	if data.has("funding"):
		company.funding.load_dict(SaveRead.dict(data, "funding"))
	if data.has("street"):
		company.street.load_dict(SaveRead.dict(data, "street"))
	if data.has("products"):
		company.products.load_dict(SaveRead.dict(data, "products"), company)
	if data.has("agents"):
		company.agents.load_dict(SaveRead.dict(data, "agents"))
	if data.has("store"):
		company.store.load_dict(SaveRead.dict(data, "store"))
	if data.has("robots"):
		company.robots.load_dict(SaveRead.dict(data, "robots"))
	company.workshop.load_dict(SaveRead.dict(data, "workshop"), game_data.gpus)
	company.megaprojects.load_dict(SaveRead.dict(data, "megaprojects"), game_data.megaprojects)
	company.tower.load_dict(SaveRead.dict(data, "tower"), game_data.tower)
	company.achievements.load_dict(SaveRead.dict(data, "achievements"), game_data.achievements)
	if data.has("feed"):
		company.feed.load_dict(SaveRead.dict(data, "feed"))
	return company
