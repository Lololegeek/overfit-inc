class_name OsApp
extends RefCounted
## Définition d'une application d'Overfit OS : nom, icône du bureau, taille de
## fenêtre par défaut et page à afficher.

var id: StringName
var title: String
var subtitle: String
var icon_text: String
var icon_color: Color
var window_size: Vector2
var page_script: GDScript


func _init(app_id: StringName, app_title: String, app_subtitle: String, glyph: String,
		color: Color, default_size: Vector2, page: GDScript) -> void:
	id = app_id
	title = app_title
	subtitle = app_subtitle
	icon_text = glyph
	icon_color = color
	window_size = default_size
	page_script = page


## Crée une page neuve, à lier à la partie avant affichage.
func create_page() -> OsAppPage:
	return page_script.new() as OsAppPage
