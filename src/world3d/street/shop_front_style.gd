class_name ShopFrontStyle
extends RefCounted
## Devanture d'une boutique (street.json, clé « front ») : style des travées
## (bois mouluré, métal, faïence), couleur de la peinture, enseigne en relief
## posée sur le bandeau, et objets devant la façade (enseigne drapeau, stores,
## étal), x le long de la façade, y la hauteur, z vers le trottoir.

const STYLES: Array[StringName] = [&"wood", &"metal", &"tile"]

## Vide : devanture d'origine du kit d'immeuble.
var style: StringName = &""
var paint: Color = Color(0.2, 0.2, 0.22)
## Décor de l'enseigne ; vide : le nom est écrit sur le bandeau.
var sign_prop: StringName = &""
var items: Array[Placement] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ShopFrontStyle:
	var front: ShopFrontStyle = ShopFrontStyle.new()
	if not data.has("front"):
		return front
	var own: String = "%s.front" % context
	if not data["front"] is Dictionary:
		reader.add_error(own, "« front » doit être un objet")
		return front
	var record: Dictionary = data["front"]
	front.style = StringName(reader.read_string(record, "style", own))
	if not STYLES.has(front.style):
		reader.add_error(own, "style de devanture inconnu « %s »" % front.style)
		front.style = &""
	front.paint = KitReader.color(record, "paint", own, reader, front.paint)
	front.sign_prop = StringName(reader.read_optional_string(record, "sign", own))
	if record.has("items"):
		for item: Dictionary in reader.read_records(record, "items", own):
			front.items.append(Placement.from_dict(item, "%s.items" % own, reader, null))
	return front


## Demi-pilier au bord d'une travée : ce que la vitrine laisse au mur.
func pillar_width() -> float:
	return 0.085 if style == &"metal" else 0.115


## Recul de l'enseigne : elle passe devant la corniche des devantures en bois.
func sign_outset() -> float:
	return 0.22 if style == &"wood" else 0.1


## Module de travée à poser à la place de celui du kit d'immeuble.
func module(prop_id: StringName) -> StringName:
	if style.is_empty():
		return prop_id
	match prop_id:
		&"fk_shopfront":
			return StringName("front_%s" % style)
		&"fk_shopdoor":
			return StringName("front_%s_door" % style)
	return prop_id
