extends SceneTree
## Refait `openxr_action_map.tres` : la carte par défaut de Godot ne connaît que
## les manettes Quest et Pico ; on y ajoute celles des casques d'ordinateur.
##   godot --headless --path . -s tools/make_action_map.gd

const PATH: String = "res://openxr_action_map.tres"
## Action du jeu, puis chemin OpenXR sous chaque main.
const COMMON: Array[Array] = [
	["default_pose", "input/aim/pose"], ["aim_pose", "input/aim/pose"], ["grip_pose", "input/grip/pose"],
	["trigger", "input/trigger/value"], ["haptic", "output/haptic"],
]
const STICK: Array[Array] = [["primary", "input/thumbstick"], ["primary_click", "input/thumbstick/click"]]
const PROFILES: Dictionary[String, Array] = {
	"/interaction_profiles/valve/index_controller": [["grip", "input/squeeze/value"], ["ax_button", "input/a/click"], ["by_button", "input/b/click"]],
	"/interaction_profiles/htc/vive_controller": [["grip", "input/squeeze/click"], ["menu_button", "input/menu/click"],
		["primary", "input/trackpad"], ["primary_click", "input/trackpad/click"]],
	"/interaction_profiles/microsoft/motion_controller": [["grip", "input/squeeze/click"], ["menu_button", "input/menu/click"]],
	"/interaction_profiles/hp/mixed_reality_controller": [["grip", "input/squeeze/value"], ["menu_button", "input/menu/click"]],
}
const WITHOUT_STICK: String = "/interaction_profiles/htc/vive_controller"
## Lettres différentes à gauche et à droite.
const LETTERS: Dictionary[String, Array] = {
	"/interaction_profiles/hp/mixed_reality_controller": [["ax_button", "x", "a"], ["by_button", "y", "b"]],
}


func _initialize() -> void:
	var map: OpenXRActionMap = OpenXRActionMap.new()
	map.create_default_action_sets()
	for k: int in map.get_interaction_profile_count():
		_drop_palm(map.get_interaction_profile(k))
	for path: String in PROFILES:
		if map.find_interaction_profile(path) == null:
			map.add_interaction_profile(_profile(map, path))
	print("Carte des manettes : %d profils, erreur %d" % [map.get_interaction_profile_count(), ResourceSaver.save(map, PATH)])
	quit()


## La paume ne sert pas au jeu, et un logiciel de casque qui ne la connaît pas
## refuserait toute la manette avec elle.
func _drop_palm(profile: OpenXRInteractionProfile) -> void:
	profile.bindings = profile.bindings.filter(func(binding: OpenXRIPBinding) -> bool:
		return not binding.binding_path.contains("/grip_surface/") and not binding.binding_path.contains("/palm_ext/"))


func _profile(map: OpenXRActionMap, path: String) -> OpenXRInteractionProfile:
	var profile: OpenXRInteractionProfile = OpenXRInteractionProfile.new()
	profile.interaction_profile_path = path
	var bindings: Array = []
	var pairs: Array[Array] = COMMON.duplicate()
	pairs.append_array(PROFILES[path])
	if path != WITHOUT_STICK:
		pairs.append_array(STICK)
	for side: int in 2:
		for pair: Array in pairs:
			bindings.append(_bind(map, side, pair[0], pair[1]))
		for letter: Array in LETTERS.get(path, []):
			bindings.append(_bind(map, side, letter[0], "input/%s/click" % letter[1 + side]))
	profile.bindings = bindings
	return profile


func _bind(map: OpenXRActionMap, side: int, action: String, path: String) -> OpenXRIPBinding:
	var binding: OpenXRIPBinding = OpenXRIPBinding.new()
	binding.action = map.get_action_set(0).actions.filter(func(one: OpenXRAction) -> bool: return one.resource_name == action)[0]
	binding.binding_path = "/user/hand/%s/%s" % ["left" if side == 0 else "right", path]
	return binding
