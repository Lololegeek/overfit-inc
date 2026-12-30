class_name LevelFeatures
extends RefCounted
## Nom, phrase et couleur de chaque chose qu'un niveau débloque : les applis
## du PC (`OsApps`) et les activités du monde (rue, voiture, défis, agences).

const STREET: StringName = &"street"
const CAR: StringName = &"car"
const CHALLENGES: StringName = &"challenges"
const AGENCIES: StringName = &"agencies"
## Activités hors du PC : [nom, phrase, couleur].
const WORLD: Dictionary[StringName, Array] = {
	STREET: ["La rue", "Sortir du garage : boutiques, passants, Kévin et son kebab", Color(0.98, 0.62, 0.35)],
	CAR: ["La voiture", "Conduire dans la rue (et se garer, en théorie)", Color(0.55, 0.75, 1.0)],
	CHALLENGES: ["Défis de la semaine", "Un défi tous les lundis, avec une prime", Color(0.98, 0.8, 0.35)],
	AGENCIES: ["Agences de robots", "Envoyer vos robots à Lille, à Vegas ou sur la Lune (dans RoboFab)", Color(0.45, 0.82, 0.78)],
}


static func is_known(feature: StringName) -> bool:
	return WORLD.has(feature) or OsApps.find(feature) != null


static func title(feature: StringName) -> String:
	if WORLD.has(feature):
		return String(WORLD[feature][0])
	var app: OsApp = OsApps.find(feature)
	return app.title if app != null else String(feature)


static func line(feature: StringName) -> String:
	if WORLD.has(feature):
		return String(WORLD[feature][1])
	var app: OsApp = OsApps.find(feature)
	return app.subtitle if app != null else ""


static func color(feature: StringName) -> Color:
	if WORLD.has(feature):
		return WORLD[feature][2]
	var app: OsApp = OsApps.find(feature)
	return app.icon_color if app != null else OsStyle.ACCENT


## Les noms, séparés par des virgules (« Overfit Cloud, Défis de la semaine »).
static func names(features: Array[StringName]) -> String:
	var parts: PackedStringArray = []
	for feature: StringName in features:
		parts.append(title(feature))
	return ", ".join(parts)


## Tuile d'icône, comme sur le bureau du PC.
static func icon(feature: StringName, side: float) -> OsIcon:
	var tile: OsIcon = OsIcon.new()
	tile.name = "Icon"
	tile.glyph = feature
	tile.tint = color(feature)
	tile.custom_minimum_size = Vector2(side, side)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tile
