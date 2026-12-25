extends Node
## Scène de démarrage : affiche l'écran titre tout de suite, puis charge la
## scène de jeu (garage, joueur, HUD, PC) pendant qu'on est sur le menu.
## Le choix fait sur l'écran titre est transmis à la scène de jeu.

const MAIN_SCENE: String = "res://src/game/main.tscn"
## Laisse l'écran titre apparaître (animations) avant de lancer le chargement :
## sur le web sans threads, le chargement bloque l'affichage le temps qu'il dure.
const LOAD_DELAY_S: float = 1.4

var _title: TitleScreen = TitleScreen.new()
var _loading: LoadingCard = LoadingCard.new()
var _requested: bool = false
var _packed: PackedScene = null
var _chosen: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if VrLaunch.is_requested() and not VrMode.active:
		_open_headset()
		return
	_rng.randomize()
	var graphics: GraphicsSettings = GraphicsSettingsStore.new().load_or_default(GraphicsController.is_mobile())
	get_window().content_scale_factor = graphics.ui_scale
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var data: GameData = GameData.load_all()
	BootHandoff.give_data(data)
	add_child(_title)
	add_child(_loading)
	_title.new_game_requested.connect(_choose.bind(BootHandoff.NEW_GAME, 0))
	_title.sandbox_requested.connect(_choose.bind(BootHandoff.SANDBOX, 0))
	_title.load_requested.connect(func(slot: int) -> void: _choose(BootHandoff.LOAD, slot))
	_title.open(SaveSlots.new(), data, _rng.randi())
	get_tree().create_timer(LOAD_DELAY_S).timeout.connect(_request_load)


## Lancé pour le casque : la vraie scène de départ est `VrGame`, qui rouvrira
## cet écran titre sur son écran flottant.
func _open_headset() -> void:
	set_process(false)
	if VrLaunch.has_headset():
		get_tree().change_scene_to_file.call_deferred(VrLaunch.VR_SCENE)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		add_child(VrNoHeadset.new())


func _process(_delta: float) -> void:
	if not _requested or _packed != null:
		return
	var progress: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(MAIN_SCENE, progress)
	if not progress.is_empty():
		_loading.set_progress(float(progress[0]))
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			_packed = ResourceLoader.load_threaded_get(MAIN_SCENE) as PackedScene
			_enter_game_if_ready()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			# Dernier recours : chargement direct (bloquant).
			push_warning("Chargement en arrière-plan impossible, chargement direct de la scène de jeu.")
			_packed = load(MAIN_SCENE) as PackedScene
			_enter_game_if_ready()


func _request_load() -> void:
	if _requested:
		return
	_requested = true
	if not OS.has_feature("threads"):
		# Web sans threads : load_threaded_request n'aboutit jamais, on charge
		# directement (bloquant quelques secondes, l'écran titre est déjà là).
		_packed = load(MAIN_SCENE) as PackedScene
		_enter_game_if_ready()
		return
	var error: Error = ResourceLoader.load_threaded_request(MAIN_SCENE)
	if error != OK:
		push_warning("load_threaded_request a échoué (%s), chargement direct." % error_string(error))
		_packed = load(MAIN_SCENE) as PackedScene
		_enter_game_if_ready()


func _choose(choice: StringName, slot: int) -> void:
	if _chosen:
		return
	_chosen = true
	BootHandoff.choose(choice, slot)
	if _packed == null:
		_loading.open(_rng.randi())
		# Une image pour afficher la carte avant un chargement qui peut bloquer.
		get_tree().create_timer(0.1).timeout.connect(_request_load)
	_enter_game_if_ready()


## Entre dans le jeu une fois le choix fait et la scène chargée.
func _enter_game_if_ready() -> void:
	if not _chosen or _packed == null:
		return
	set_process(false)
	SceneHost.swap(self, _packed.instantiate())
