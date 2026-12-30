class_name GameData
extends RefCounted
## Toutes les données statiques du jeu (catalogues et coefficients), chargées en une fois.
## Les erreurs de tous les fichiers sont regroupées : le jeu peut les afficher toutes.

var gpus: GpuCatalog
var models: ModelCatalog
var quantizations: QuantizationCatalog
var benches: BenchCatalog
var perf: PerfCoefficients
var scaling: ScalingCoefficients
var clients: ClientCatalog
var economy: EconomySettings
var providers: ProviderCatalog
var loans: LoanCatalog
var competitors: CompetitorCatalog
var events: EventCatalog
var tiers: TierCatalog
var levels: LevelCatalog
var prologue: PrologueCatalog
var mail: MailTemplateCatalog
var goals: GoalCatalog
var training: TrainingSettings
var infra: InfraSettings
var staff: StaffSettings
var saga: SagaSettings
var funding: FundingSettings
var street: StreetSettings
var products: ProductSettings
var megaprojects: MegaprojectSettings
var achievements: AchievementCatalog
var feed: FeedSettings
var careers: CareerCatalog
var acquisitions: AcquisitionSettings
var challenges: ChallengeCatalog
var robots: RobotSettings
var tower: TowerSettings
var workshop: WorkshopSettings
var agents: AgentSettings
var consumer: ConsumerSettings
var _errors: Array[String] = []


static func load_all() -> GameData:
	var reader: DataReader = DataReader.new()
	var data: GameData = GameData.new()
	data.gpus = GpuCatalog.load_file(reader)
	data.models = ModelCatalog.load_file(reader)
	data.quantizations = QuantizationCatalog.load_file(reader)
	data.benches = BenchCatalog.load_file(reader)
	data.perf = PerfCoefficients.load_file(reader)
	data.scaling = ScalingCoefficients.load_file(reader)
	data.clients = ClientCatalog.load_file(reader, data.benches)
	data.economy = EconomySettings.load_file(reader, data.gpus)
	data.providers = ProviderCatalog.load_file(reader, data.gpus)
	data.loans = LoanCatalog.load_file(reader)
	data.competitors = CompetitorCatalog.load_file(reader, data.benches)
	data.events = EventCatalog.load_file(reader)
	data.tiers = TierCatalog.load_file(reader)
	data.levels = LevelCatalog.load_file(reader)
	data.prologue = PrologueCatalog.load_file(reader)
	data.mail = MailTemplateCatalog.load_file(reader, data.clients)
	data.goals = GoalCatalog.load_file(reader)
	data.training = TrainingSettings.load_file(reader)
	data.infra = InfraSettings.load_file(reader)
	data.staff = StaffSettings.load_file(reader)
	data.saga = SagaSettings.load_file(reader)
	data.funding = FundingSettings.load_file(reader)
	data.street = StreetSettings.load_file(reader)
	data.products = ProductSettings.load_file(reader)
	data.megaprojects = MegaprojectSettings.load_file(reader)
	data.achievements = AchievementCatalog.load_file(reader)
	data.feed = FeedSettings.load_file(reader)
	data.careers = CareerCatalog.load_file(reader)
	data.acquisitions = AcquisitionSettings.load_file(reader)
	data.challenges = ChallengeCatalog.load_file(reader)
	data.robots = RobotSettings.load_file(reader)
	data.tower = TowerSettings.load_file(reader)
	data.workshop = WorkshopSettings.load_file(reader)
	data.agents = AgentSettings.load_file(reader)
	data.consumer = ConsumerSettings.load_file(reader)
	data._errors = reader.errors()
	return data


func is_valid() -> bool:
	return _errors.is_empty()


func errors() -> Array[String]:
	return _errors.duplicate()


## Résumé lisible, par exemple "20 GPU · 18 modèles · 7 quantifications · 4 benchs · 5 clients · 2 hébergeurs · 3 concurrents · 8 événements".
func summary() -> String:
	return "%d GPU · %d modèles · %d quantifications · %d benchs · %d clients · %d hébergeurs · %d concurrents · %d événements" % [
		gpus.size(), models.size(), quantizations.size(), benches.size(), clients.size(), providers.size(),
		competitors.size(), events.size(),
	]
