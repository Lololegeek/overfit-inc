class_name BuildInfo
extends RefCounted
## Informations de build lues dans project.godot.
## La CI y injecte la version de chaque release (voir docs/VERSIONING.md).

const NAME_SETTING: String = "application/config/name"
const VERSION_SETTING: String = "application/config/version"


static func game_name() -> String:
	return str(ProjectSettings.get_setting(NAME_SETTING, "Overfit Inc."))


static func version() -> String:
	return str(ProjectSettings.get_setting(VERSION_SETTING, "0.0.0-dev"))


## Libellé affiché en jeu, par exemple "Overfit Inc. v0.1.0".
static func display_label() -> String:
	return "%s v%s" % [game_name(), version()]
