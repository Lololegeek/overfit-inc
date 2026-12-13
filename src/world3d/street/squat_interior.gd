class_name SquatInterior
extends RefCounted
## Rez-de-chaussée du squat : murs décrépis, matelas, canapé défoncé, poêle
## dans un bidon, groupe électrogène (street.json) et ses occupants, éclairés
## par une ampoule nue et la lueur orangée du poêle.

const BULB_COLOR: Color = Color(1.0, 0.78, 0.5)
const STOVE_COLOR: Color = Color(1.0, 0.45, 0.15)
const STOVE_PROP: StringName = &"barrel_stove"


static func build(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog,
		people: PeopleCatalog = null) -> void:
	var interior: Node3D = Node3D.new()
	interior.name = "Interior"
	root.add_child(interior)
	var inner: Vector2 = InteriorShell.inner_size(building, layout)
	var ceiling: float = layout.ground_ceiling()
	var back: float = -inner.y * 0.5
	InteriorShell.line(interior, inner, ceiling, layout, building)
	InteriorShell.furnish(interior, building.interior, props, back)
	InteriorShell.populate(interior, building.people, people, back)
	InteriorShell.place(interior, props, &"bare_bulb", Vector3(0, ceiling - 0.17, -inner.y * 0.1), 0.0)
	InteriorShell.light(interior, "Bulb", Vector3(0, ceiling - 0.35, -inner.y * 0.1), BULB_COLOR, 0.9,
			maxf(inner.x, inner.y) * 0.75)
	for placement: Placement in building.interior:
		if placement.prop_id == STOVE_PROP:
			InteriorShell.light(interior, "StoveGlow", placement.position + Vector3(0, 1.1, back), STOVE_COLOR,
					1.2, 4.5)
