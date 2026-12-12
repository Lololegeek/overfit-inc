class_name ExactFloats
extends RefCounted
## Les décimaux d'une sauvegarde gardent tous leurs bits.
##
## Le lecteur JSON de Godot arrondit parfois le dernier chiffre d'un float : une
## partie rechargée divergerait alors de l'originale. Chaque float est donc écrit
## comme le texte « f64:<bits> » (ses 64 bits en entier), puis relu à l'identique.

const PREFIX: String = "f64:"


## Copie de `value` où chaque float est remplacé par son texte exact.
static func pack(value: Variant) -> Variant:
	if value is float:
		var bytes: PackedByteArray = PackedByteArray()
		bytes.resize(8)
		bytes.encode_double(0, value as float)
		return PREFIX + str(bytes.decode_s64(0))
	if value is Dictionary:
		var packed: Dictionary = {}
		var source: Dictionary = value
		for key: Variant in source:
			packed[key] = pack(source[key])
		return packed
	if value is Array:
		var items: Array = []
		for item: Variant in value as Array:
			items.append(pack(item))
		return items
	return value


## Inverse de `pack` : chaque texte « f64:<bits> » redevient le float d'origine.
static func unpack(value: Variant) -> Variant:
	if value is String and (value as String).begins_with(PREFIX):
		var bytes: PackedByteArray = PackedByteArray()
		bytes.resize(8)
		bytes.encode_s64(0, (value as String).substr(PREFIX.length()).to_int())
		return bytes.decode_double(0)
	if value is Dictionary:
		var unpacked: Dictionary = {}
		var source: Dictionary = value
		for key: Variant in source:
			unpacked[key] = unpack(source[key])
		return unpacked
	if value is Array:
		var items: Array = []
		for item: Variant in value as Array:
			items.append(unpack(item))
		return items
	return value
