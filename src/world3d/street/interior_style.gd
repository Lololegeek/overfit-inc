class_name InteriorStyle
extends RefCounted
## Revêtements de l'intérieur d'une boutique (street.json, clé « inside ») :
## sol, murs et soubassement facultatif (lambris, carrelage jusqu'à mi-hauteur).
## Toutes les sortes viennent de SurfaceLibrary.

const DEFAULT_FLOOR: StringName = &"floor_tiles"
const DEFAULT_WALL: StringName = &"painted_plaster"
const DEFAULT_COUNTER: StringName = &"counter"
const DEFAULT_LIGHT: Color = Color(1.0, 0.93, 0.82)
## Hauteur du soubassement (m).
const WAINSCOT_HEIGHT: float = 1.15

var ground: StringName = DEFAULT_FLOOR
var wall: StringName = DEFAULT_WALL
## Vide : pas de soubassement.
var wainscot: StringName = &""
## Meuble-comptoir de la boutique ; sans précision, le comptoir en bois et sa
## vieille caisse.
var counter: StringName = DEFAULT_COUNTER
## Teinte de l'éclairage : néon blanc du kebab, violet des faux avis...
var light: Color = DEFAULT_LIGHT


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> InteriorStyle:
	var style: InteriorStyle = InteriorStyle.new()
	if not data.has("inside"):
		return style
	var own: String = "%s.inside" % context
	if not data["inside"] is Dictionary:
		reader.add_error(own, "« inside » doit être un objet")
		return style
	var inside: Dictionary = data["inside"]
	style.ground = _surface(inside, "floor", own, reader, DEFAULT_FLOOR)
	style.wall = _surface(inside, "wall", own, reader, DEFAULT_WALL)
	style.wainscot = _surface(inside, "wainscot", own, reader, &"")
	var counter: String = reader.read_optional_string(inside, "counter", own)
	if not counter.is_empty():
		style.counter = StringName(counter)
	style.light = KitReader.color(inside, "light", own, reader, DEFAULT_LIGHT)
	return style


## Les murs enduits prennent une pointe de la couleur de la boutique ; les
## carrelages, lambris et papiers peints gardent leurs couleurs.
func wall_tint(accent: Color) -> Color:
	return Color.WHITE.lerp(accent, 0.12) if wall == DEFAULT_WALL else Color.WHITE


func has_wainscot() -> bool:
	return not wainscot.is_empty()


static func _surface(data: Dictionary, key: String, context: String, reader: DataReader,
		fallback: StringName) -> StringName:
	var value: String = reader.read_optional_string(data, key, context)
	if value.is_empty():
		return fallback
	if not SurfaceLibrary.has(StringName(value)):
		reader.add_error(context, "revêtement inconnu « %s »" % value)
		return fallback
	return StringName(value)
