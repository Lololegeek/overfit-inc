extends GutTest
## Garde-fous sur la configuration du projet : ces réglages conditionnent
## l'export web et l'affichage de la version en jeu.


## Forward+ sur ordinateur pour la qualité ; Compatibility est requis sur le
## web et garde le téléphone au frais.
func test_renderer_is_forward_plus_on_desktop_and_compatibility_elsewhere() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "forward_plus")
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"), "gl_compatibility")
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method.web"), "gl_compatibility",
			"Le rendu Compatibility est requis pour l'export web.")


func test_version_is_defined() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	assert_ne(version, "", "application/config/version doit exister : la CI y injecte la version.")


func test_untyped_declarations_are_errors() -> void:
	var level: int = ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration")
	assert_eq(level, 2, "Les déclarations non typées doivent rester des erreurs.")
