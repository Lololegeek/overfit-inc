class_name EconomySettings
extends RefCounted
## Réglages économiques de départ et d'équilibrage (data/economy.json).

const DEFAULT_PATH: String = "res://data/economy.json"
const ROOT_KEY: String = "economy"
const CENTS_PER_EURO: int = 100

var starting_cash_cents: int
var starting_reputation: float
var rent_per_day_cents: int
var electricity_eur_per_kwh: float
var starting_gpu: StringName
var starting_gpu_count: int
var offers_per_day_base: float
var offers_per_day_per_10_reputation: float
var max_open_offers: int
var reputation_per_good_day: float
var reputation_per_bad_day: float
## Réputation perdue au plus par jour à cause des SLA ratés (une panne ne coule pas tout).
var max_sla_reputation_loss_per_day: float
## Réputation gagnée au plus par jour grâce aux SLA tenus et aux contrats finis
## (elle se mérite dans la durée).
var max_sla_reputation_gain_per_day: float
var reputation_contract_completed: float
var reputation_contract_cancelled: float
## Pénalité de résiliation, en jours de paiement.
var cancellation_penalty_days: int
## Jours de trésorerie négative tolérés avant la faillite.
var bankruptcy_grace_days: int
## Longueur d'une saison des classements, et réputation gagnée sur le podium.
var season_days: int
## Chance par jour qu'une polémique d'un concurrent fasse l'actualité.
var drama_chance_per_day: float = 0.3
var season_rewards: Array[float] = []
## Progression des concurrents : logit gagné par point de `score_gain`.
var rival_logit_per_point: float = 0.02


static func load_file(reader: DataReader, gpus: GpuCatalog, path: String = DEFAULT_PATH) -> EconomySettings:
	var root: Dictionary = JsonLoader.load_object(path, reader)
	var raw: Variant = root.get(ROOT_KEY, {})
	if not raw is Dictionary:
		reader.add_error(path, "« %s » doit être un objet" % ROOT_KEY)
		raw = {}
	return from_dict(raw as Dictionary, path, reader, gpus)


static func from_dict(data: Dictionary, context: String, reader: DataReader, gpus: GpuCatalog) -> EconomySettings:
	var settings: EconomySettings = EconomySettings.new()
	settings.starting_cash_cents = roundi(reader.read_float(data, "starting_cash_eur", context, 0.0) * CENTS_PER_EURO)
	settings.starting_reputation = reader.read_float(data, "starting_reputation", context, Reputation.MIN, Reputation.MAX)
	settings.rent_per_day_cents = roundi(reader.read_float(data, "rent_per_day_eur", context, 0.0) * CENTS_PER_EURO)
	settings.electricity_eur_per_kwh = reader.read_float(data, "electricity_eur_per_kwh", context, 0.0, 10.0)
	settings.starting_gpu = StringName(reader.read_string(data, "starting_gpu", context))
	settings.starting_gpu_count = reader.read_int(data, "starting_gpu_count", context, 1, 64)
	settings.offers_per_day_base = reader.read_float(data, "offers_per_day_base", context, 0.0, 50.0)
	settings.offers_per_day_per_10_reputation = reader.read_float(data, "offers_per_day_per_10_reputation", context, 0.0, 50.0)
	settings.max_open_offers = reader.read_int(data, "max_open_offers", context, 1, 100)
	settings.reputation_per_good_day = reader.read_float(data, "reputation_per_good_day", context, 0.0, 100.0)
	settings.reputation_per_bad_day = reader.read_float(data, "reputation_per_bad_day", context, -100.0, 0.0)
	settings.max_sla_reputation_gain_per_day = reader.read_optional_float(data, "max_sla_reputation_gain_per_day", context, 100.0, 0.0, 100.0)
	settings.max_sla_reputation_loss_per_day = reader.read_optional_float(data, "max_sla_reputation_loss_per_day", context, 100.0, 0.0, 100.0)
	settings.reputation_contract_completed = reader.read_float(data, "reputation_contract_completed", context, 0.0, 100.0)
	settings.reputation_contract_cancelled = reader.read_float(data, "reputation_contract_cancelled", context, -100.0, 0.0)
	settings.cancellation_penalty_days = reader.read_int(data, "cancellation_penalty_days", context, 0, 365)
	settings.bankruptcy_grace_days = reader.read_int(data, "bankruptcy_grace_days", context, 0, 365)
	settings.season_days = reader.read_int(data, "season_days", context, 7, 3650)
	settings.drama_chance_per_day = reader.read_optional_float(data, "drama_chance_per_day", context, 0.3, 0.0, 1.0)
	settings.rival_logit_per_point = reader.read_optional_float(data, "rival_logit_per_point", context, 0.02, 0.0, 1.0)
	for key: String in ["season_reward_first", "season_reward_second", "season_reward_third"]:
		settings.season_rewards.append(reader.read_float(data, key, context, 0.0, 100.0))
	if gpus.find(settings.starting_gpu) == null:
		reader.add_error(context, "GPU de départ inconnu « %s »" % settings.starting_gpu)
	return settings


## Offres de contrat attendues par jour pour une réputation donnée.
func offers_per_day(reputation: float) -> float:
	return offers_per_day_base + offers_per_day_per_10_reputation * reputation / 10.0
