class_name OsAppPage
extends VBoxContainer
## Contenu d'une fenêtre d'application d'Overfit OS. La page se lie à la partie
## une fois, puis se reconstruit entièrement à chaque `refresh`.

signal message(text: String, is_error: bool)
## La page propose d'ouvrir une autre appli (bouton « Ouvrir GPU Manager »…).
signal app_requested(app_id: StringName)

var _session: GameSession


func bind(session: GameSession) -> void:
	_session = session
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)


## Reconstruit la page à partir de l'état de la partie.
func refresh() -> void:
	pass
