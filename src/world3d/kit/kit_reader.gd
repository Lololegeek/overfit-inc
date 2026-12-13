class_name KitReader
extends RefCounted
## Lecture des champs propres aux décors 3D : vecteurs [x, y, z] et couleurs
## « #rrggbb ». Les erreurs passent par le DataReader comme pour la simulation.


static func vec3(data: Dictionary, key: String, context: String, reader: DataReader,
		default: Vector3 = Vector3.ZERO, required: bool = true) -> Vector3:
	if not data.has(key):
		if required:
			reader.add_error(context, "vecteur « %s » manquant" % key)
		return default
	var raw: Variant = data[key]
	if raw is Array and (raw as Array).size() == 3:
		var values: Array = raw as Array
		if (values[0] is float or values[0] is int) and (values[1] is float or values[1] is int) \
				and (values[2] is float or values[2] is int):
			return Vector3(float(values[0]), float(values[1]), float(values[2]))
	reader.add_error(context, "« %s » doit être une liste de 3 nombres" % key)
	return default


static func color(data: Dictionary, key: String, context: String, reader: DataReader,
		default: Color = Color.WHITE) -> Color:
	if not data.has(key):
		return default
	var raw: Variant = data[key]
	if raw is String and Color.html_is_valid(raw as String):
		return Color.html(raw as String)
	reader.add_error(context, "« %s » doit être une couleur « #rrggbb »" % key)
	return default
