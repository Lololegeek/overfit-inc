class_name OfficeStyle
extends RefCounted
## Matières et gros œuvre d'un lieu (offices.json, clé « style ») : revêtements
## du sol, des murs, du mur du fond et du plafond, soubassement et poutres
## facultatifs, paysage derrière les fenêtres.

const DEFAULT_FLOOR: StringName = &"laminate"
const DEFAULT_WALL: StringName = &"painted_plaster"

var ground: StringName = DEFAULT_FLOOR
var wall: StringName = DEFAULT_WALL
var back: StringName = DEFAULT_WALL
## Vide : plafond peint, tout lisse.
var ceiling: StringName = &""
## Vide : pas de soubassement.
var wainscot: StringName = &""
## Largeur et hauteur des poutres (m) ; nul : plafond lisse.
var beams: Vector2 = Vector2.ZERO
var beam_color: Color = Color(0.2, 0.2, 0.22)
var trim_color: Color = Color(0.2, 0.19, 0.19)
var view: StringName = WindowView.DEFAULT


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> OfficeStyle:
	var style: OfficeStyle = OfficeStyle.new()
	if not data.has("style"):
		return style
	var own: String = "%s.style" % context
	if not data["style"] is Dictionary:
		reader.add_error(own, "« style » doit être un objet")
		return style
	var fields: Dictionary = data["style"]
	style.ground = _surface(fields, "floor", own, reader, style.ground)
	style.wall = _surface(fields, "wall", own, reader, style.wall)
	style.back = _surface(fields, "back", own, reader, style.wall)
	style.ceiling = _surface(fields, "ceiling", own, reader, style.ceiling)
	style.wainscot = _surface(fields, "wainscot", own, reader, style.wainscot)
	if fields.has("beams"):
		style.beams = Vector2(reader.read_optional_float(fields, "beams", own, 0.2, 0.05, 1.0),
				reader.read_optional_float(fields, "beam_height", own, 0.2, 0.05, 1.0))
	style.beam_color = KitReader.color(fields, "beam_color", own, reader, style.beam_color)
	style.trim_color = KitReader.color(fields, "trim", own, reader, style.trim_color)
	var view: String = reader.read_optional_string(fields, "view", own)
	if not view.is_empty():
		if WindowView.has(StringName(view)):
			style.view = StringName(view)
		else:
			reader.add_error(own, "paysage inconnu « %s »" % view)
	return style


## Teinte d'un revêtement : la couleur du lieu, éclaircie parce que la texture
## apporte déjà ses ombres. Briques, bois et carrelages gardent leurs couleurs.
static func tint(kind: StringName, color: Color) -> Color:
	const PAINTED: Array[StringName] = [&"painted_plaster", &"plaster", &"concrete", &"worn_concrete", &"dirty_concrete",
			&"white_brick", &"corrugated", &"floor_tiles"]
	return Color.WHITE.lerp(color, 0.6) if PAINTED.has(kind) else Color.WHITE


static func _surface(data: Dictionary, key: String, context: String, reader: DataReader,
		fallback: StringName) -> StringName:
	var value: String = reader.read_optional_string(data, key, context)
	if value.is_empty():
		return fallback
	if not SurfaceLibrary.has(StringName(value)):
		reader.add_error(context, "revêtement inconnu « %s »" % value)
		return fallback
	return StringName(value)
