class_name PersonLook
extends RefCounted
## Allure d'un personnage (data/people.json) : corps, coiffure et couleurs de
## peau, de cheveux et de vêtements. Les modèles viennent de
## art/blender/people_kit.py.

const BODIES: Array[StringName] = [&"male", &"female"]
## Coiffures présentes dans chaque corps exporté.
const HAIRS: Dictionary[StringName, Array] = {
	&"male": [&"Hair_SimpleParted", &"Hair_Buzzed", &"Hair_Long", &"none"],
	&"female": [&"Hair_Long", &"Hair_Buns", &"Hair_BuzzedFemale", &"none"],
}
## Animations exportées avec les corps (Universal Animation Library).
const ANIMATIONS: Array[StringName] = [
	&"Idle", &"Idle_Talking", &"Walk", &"Walk_Formal", &"Sprint", &"Interact",
	&"Sitting_Idle", &"Sitting_Talking", &"Dance", &"Jump_Start", &"Jump", &"Jump_Land",
	&"Death01", &"Hit_Head", &"Fixing_Kneeling", &"Crouch_Idle", &"PickUp_Table", &"Push",
]

var id: StringName
var body: StringName = &"male"
var hair: StringName = &"none"
## Barbe (corps masculin seulement).
var beard: bool = false
## Teinte multipliée sur la texture de peau (blanc : peau d'origine).
var skin: Color = Color.WHITE
var hair_color: Color = Color(0.2, 0.14, 0.1)
var shirt: Color = Color(0.6, 0.6, 0.6)
var pants: Color = Color(0.15, 0.17, 0.22)
var shoes: Color = Color(0.08, 0.08, 0.08)
var height: float = 1.0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PersonLook:
	var look: PersonLook = PersonLook.new()
	look.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, look.id]
	look.body = StringName(reader.read_string(data, "body", own))
	if not BODIES.has(look.body):
		reader.add_error(own, "corps inconnu « %s »" % look.body)
		look.body = &"male"
	look.hair = StringName(reader.read_optional_string(data, "hair", own, "none"))
	if not HAIRS[look.body].has(look.hair):
		reader.add_error(own, "coiffure « %s » absente du corps « %s »" % [look.hair, look.body])
	look.beard = reader.read_optional_bool(data, "beard", own, false)
	if look.beard and look.body != &"male":
		reader.add_error(own, "la barbe n'existe que sur le corps masculin")
	look.skin = KitReader.color(data, "skin", own, reader, Color.WHITE)
	look.hair_color = KitReader.color(data, "hair_color", own, reader, look.hair_color)
	look.shirt = KitReader.color(data, "shirt", own, reader, look.shirt)
	look.pants = KitReader.color(data, "pants", own, reader, look.pants)
	look.shoes = KitReader.color(data, "shoes", own, reader, look.shoes)
	look.height = reader.read_optional_float(data, "height", own, 1.0, 0.8, 1.2)
	return look
