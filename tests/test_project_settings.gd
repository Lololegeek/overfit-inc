extends GutTest
## Garde-fous sur la configuration du projet : ces réglages conditionnent
## l'export web et l'affichage de la version en jeu.


func test_renderer_is_compatibility() -> void:
	var method: String = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	assert_eq(method, "gl_compatibility", "Le rendu Compatibility est requis pour l'export web.")


func test_version_is_defined() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	assert_ne(version, "", "application/config/version doit exister : la CI y injecte la version.")


func test_untyped_declarations_are_errors() -> void:
	var level: int = ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration")
	assert_eq(level, 2, "Les déclarations non typées doivent rester des erreurs.")
