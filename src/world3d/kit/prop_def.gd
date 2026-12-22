class_name PropDef
extends RefCounted
## Décor 3D (data/props.json) : un bureau, un lampadaire, une machine à laver,
## un pigeon... Soit un modèle glb fait dans Blender (`model`), soit des pièces
## simples aux couleurs unies.

var id: StringName
## Le joueur bute dessus (une boîte de collision autour de l'objet).
var solid: bool = true
## Teinte par défaut des pièces « paint ».
var paint_color: Color = Color.WHITE
## Distance au-delà de laquelle l'objet n'est plus dessiné (0 : toujours).
var cull_distance: float = 0.0
## Peinture brillante (carrosserie vernie) pour les surfaces « Paint » du modèle.
var gloss: bool = false
var parts: Array[PropPart] = []
## Modèle glb du décor (vide : le décor est fait de ses pièces simples).
## Les pièces restent la boîte de collision et la solution de secours si le
## fichier manque.
var model_path: String = ""
## Version simplifiée dessinée de loin à sa place (vide : aucune), au-delà
## de `far_at` mètres : une fenêtre détaillée devient un simple rectangle.
var far: StringName = &""
var far_at: float = 40.0
## Son en boucle émis par le décor (vide : muet) : feu, musique...
var sound: StringName = &""
var sound_volume: float = 0.0
var sound_reach: float = 15.0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PropDef:
	var prop: PropDef = PropDef.new()
	prop.id = StringName(reader.read_string(data, "id", context))
	var part_context: String = "%s.%s" % [context, prop.id]
	prop.solid = reader.read_optional_bool(data, "solid", part_context, true)
	prop.paint_color = KitReader.color(data, "paint", part_context, reader, Color.WHITE)
	prop.cull_distance = reader.read_optional_float(data, "cull", part_context, 0.0, 0.0, 10_000.0)
	prop.gloss = reader.read_optional_bool(data, "gloss", part_context, false)
	prop.model_path = reader.read_optional_string(data, "model", part_context)
	if not prop.model_path.is_empty() and not ModelCache.exists(prop.model_path):
		reader.add_error(part_context, "modèle introuvable « %s »" % prop.model_path)
	if data.has("parts") or prop.model_path.is_empty():
		for record: Dictionary in reader.read_records(data, "parts", part_context):
			prop.parts.append(PropPart.from_dict(record, part_context, reader))
	prop.far = StringName(reader.read_optional_string(data, "far", part_context))
	prop.far_at = reader.read_optional_float(data, "far_at", part_context, 40.0, 5.0, 1000.0)
	if data.has("sound"):
		_read_sound(prop, data, part_context, reader)
	if prop.parts.is_empty() and prop.model_path.is_empty():
		reader.add_error(part_context, "un décor doit avoir au moins une pièce ou un modèle")
	return prop


static func _read_sound(prop: PropDef, data: Dictionary, context: String, reader: DataReader) -> void:
	if not data["sound"] is Dictionary:
		reader.add_error(context, "« sound » doit être un objet")
		return
	var sound: Dictionary = data["sound"]
	prop.sound = StringName(reader.read_string(sound, "name", context))
	prop.sound_volume = reader.read_optional_float(sound, "volume", context, 0.0, -60.0, 24.0)
	prop.sound_reach = reader.read_optional_float(sound, "reach", context, 15.0, 1.0, 200.0)
	if not SoundLibrary.exists(prop.sound):
		reader.add_error(context, "son introuvable « %s »" % prop.sound)


func has_model() -> bool:
	return not model_path.is_empty() and ModelCache.exists(model_path)


## Boîte de collision : celle des pièces si le décor en a (un arbre ne bloque
## qu'au tronc), sinon celle du modèle.
func bounds() -> AABB:
	if parts.is_empty() and has_model():
		return ModelCache.bounds(model_path)
	var box: AABB = parts[0].bounds() if not parts.is_empty() else AABB()
	for part: PropPart in parts:
		box = box.merge(part.bounds())
	return box
