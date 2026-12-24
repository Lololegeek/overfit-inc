class_name FacadeKitPlan
extends RefCounted
## Plan d'une façade montée en modules du kit d'immeuble (art/blender/facade_kit.py) :
## chaque mur est pavé de travées de ~3 m sur toute sa longueur, étage par
## étage — devantures et porte vitrée au rez-de-chaussée des boutiques, porte
## d'immeuble et fenêtres ailleurs, fenêtres à encadrements aux étages — avec
## soubassement, bandeaux d'étage, corniche et piliers d'angle. Calcul pur.

const MODULE: float = 3.0
## Baie libre de la porte vitrée (module fk_shopdoor, avant étirement).
const SHOP_DOOR: Vector2 = Vector2(1.1, 2.45)
## Partie vitrée d'une devanture, entre ses deux piliers.
const SHOPFRONT_INSET: float = 0.22
const SHOPFRONT_HEIGHT: float = 2.62
## Baie de la porte d'immeuble (module fk_door).
const ENTRANCE: Vector2 = Vector2(2.08, 2.81)
const BAND_DROP: float = 0.1


## Remplit `layout` : éléments, porte, vitrines et trous des murs.
static func fill(layout: FacadeLayout) -> void:
	var half: Vector3 = layout.size * 0.5
	var sides: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(0, 0, half.z)),
		Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(half.x, 0, 0)),
		Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -half.z)),
		Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-half.x, 0, 0)),
	]
	var lengths: Array[float] = [layout.size.x, layout.size.z, layout.size.x, layout.size.z]
	var top: float = layout.top()
	for side: int in 4:
		var length: float = lengths[side]
		var count: int = maxi(1, roundi(length / MODULE))
		var width: float = length / float(count)
		var stretch: float = width / MODULE
		var placement: Transform3D = sides[side]
		for level: int in layout.floors():
			var y: float = level * FacadeLayout.FLOOR_HEIGHT
			for index: int in count:
				var x: float = -length * 0.5 + width * (float(index) + 0.5)
				var module: StringName = _module(layout, side, level, index, count)
				_add(layout, module, placement, x, y, stretch)
				if side == 0 and level == 0:
					_ground_openings(layout, module, x, stretch)
				if level == 0 and module != &"fk_shopfront" and module != &"fk_shopdoor":
					_add(layout, &"fk_plinth", placement, x, 0.0, stretch)
				if level > 0:
					_add(layout, &"fk_band", placement, x, y - BAND_DROP, stretch)
			_add(layout, &"fk_corner", placement, -length * 0.5, y, 1.0)
			if level > 0:
				_add(layout, &"fk_band_corner", placement, -length * 0.5, y - BAND_DROP, 1.0)
		_add(layout, &"fk_plinth_corner", placement, -length * 0.5, 0.0, 1.0)
		for index: int in count:
			_add(layout, &"fk_crown", placement, -length * 0.5 + width * (float(index) + 0.5), top, stretch)
		_add(layout, &"fk_crown_corner", placement, -length * 0.5, top, 1.0)


## Module d'une travée : mur 0 = façade, 1/3 = côtés, 2 = arrière.
static func _module(layout: FacadeLayout, side: int, level: int, index: int, count: int) -> StringName:
	if side == 2:
		return &"fk_wall"
	if side != 0:
		if level == 0 and layout.kind == &"shop":
			return &"fk_wall"
		return &"fk_window_small"
	if level == 0:
		if layout.kind == &"shop":
			return &"fk_shopdoor" if index == count - 1 else &"fk_shopfront"
		if index != count / 2:
			return &"fk_window"
		# Les locaux ont un hall où l'on entre à pied : porte vitrée ouverte.
		return &"fk_shopdoor" if layout.has_open_door() else &"fk_door"
	if level == 1:
		return &"fk_window_tall"
	if level == layout.floors() - 1 and layout.floors() >= 4:
		return &"fk_window_small"
	return &"fk_window_double" if count >= 3 and index % 2 == 1 else &"fk_window"


## Baies du rez-de-chaussée en façade : la porte vitrée des boutiques est un
## vrai passage (boutiques et locaux) ; les devantures laissent voir
## l'intérieur ; la porte d'immeuble reste fermée.
static func _ground_openings(layout: FacadeLayout, module: StringName, x: float, stretch: float) -> void:
	match module:
		&"fk_shopdoor":
			layout.door = Rect2(x - SHOP_DOOR.x * 0.5 * stretch, 0.0, SHOP_DOOR.x * stretch, SHOP_DOOR.y)
			layout.front().openings.append(layout.door)
			_add_storefront(layout, x, stretch)
		&"fk_shopfront":
			_add_storefront(layout, x, stretch)
		&"fk_door":
			layout.door = Rect2(x - ENTRANCE.x * 0.5 * stretch, 0.0, ENTRANCE.x * stretch, ENTRANCE.y)


static func _add_storefront(layout: FacadeLayout, x: float, stretch: float) -> void:
	var glazed: float = (MODULE - layout.shopfront_inset * 2.0) * stretch
	layout.storefronts.append(Rect2(x - glazed * 0.5, 0.0, glazed, SHOPFRONT_HEIGHT))


static func _add(layout: FacadeLayout, module: StringName, wall: Transform3D, x: float, y: float,
		stretch: float) -> void:
	var local: Transform3D = Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(x, y, 0.0))
	layout.elements.append(FacadeLayout.Element.new(module, wall * local))
