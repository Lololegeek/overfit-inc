class_name VrLaunch
extends RefCounted
## Passage du jeu d'ordinateur au casque et retour. OpenXR ne s'allume qu'au
## démarrage du moteur : on relance donc le jeu avec les bons arguments. Sans
## eux, rien de la VR n'est chargé et SteamVR ne s'ouvre pas tout seul.

const FLAG: String = "--vr"
## Pas Forward+ : sa passe de profondeur préalable ne tombe pas au pixel près sur
## le dessin en vue stéréo, et les objets éclairés se trouent (vu sur un vrai
## casque). Le rendu « mobile » de Vulkan n'en a pas, et il est plus léger.
const RENDERING: String = "mobile"
const VR_SCENE: String = "res://src/vr/vr_game.tscn"


## Vrai si ce lancement-ci est pour le casque.
static func is_requested() -> bool:
	return OS.get_cmdline_user_args().has(FLAG)


## Vrai là où un casque relié peut exister : Windows et Linux.
static func is_available() -> bool:
	return OS.has_feature("windows") or OS.has_feature("linux")


## Arguments de lancement, pour le casque ou pour l'écran.
static func arguments(in_headset: bool) -> PackedStringArray:
	var result: PackedStringArray = []
	if OS.has_feature("editor"):
		result.append_array(["--path", ProjectSettings.globalize_path("res://")])
	if in_headset:
		result.append_array(["--xr-mode", "on", "--rendering-method", RENDERING, "--", FLAG])
	return result


## Ferme le jeu et le rouvre dans le casque, ou sur l'écran.
static func restart(tree: SceneTree, in_headset: bool) -> void:
	OS.set_restart_on_exit(true, arguments(in_headset))
	tree.quit()


## Vrai si un casque répond (SteamVR, Meta Quest Link…).
static func has_headset() -> bool:
	var headset: XRInterface = XRServer.find_interface("OpenXR")
	return headset != null and (headset.is_initialized() or headset.initialize())
