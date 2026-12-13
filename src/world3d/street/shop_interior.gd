class_name ShopInterior
extends RefCounted
## Intérieur d'une boutique de la rue, au rez-de-chaussée : sol, murs et
## soubassement propres à la boutique (InteriorShell), comptoir en bois face à
## la porte (on y parle au vendeur, ce qui ouvre la boutique), caisse, rayons
## garnis et néons.

const COUNTER_ACTION: StringName = &"open_shop"
const COUNTER_PROMPT: String = "Parler au vendeur"
const LIGHT_COLOR: Color = Color(1.0, 0.93, 0.82)
## Comptoir, dans le repère du mur du fond, et hauteur de son plateau.
const COUNTER_AT: Vector3 = Vector3(-0.6, 0, 2.4)
const COUNTER_TOP: float = 1.09


static func build(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog,
		people: PeopleCatalog = null) -> void:
	var interior: Node3D = Node3D.new()
	interior.name = "Interior"
	root.add_child(interior)
	var inner: Vector2 = InteriorShell.inner_size(building, layout)
	var ceiling: float = layout.ground_ceiling()
	var back: float = -inner.y * 0.5
	InteriorShell.line(interior, inner, ceiling, layout, building)
	var counter_at: Vector3 = COUNTER_AT + Vector3(0, 0, back)
	InteriorShell.place(interior, props, &"counter", counter_at, 0.0)
	InteriorShell.place(interior, props, &"cash_register", counter_at + Vector3(0.45, COUNTER_TOP, -0.05), 90.0)
	_furnish(interior, building, props, inner, back)
	InteriorShell.populate(interior, building.people, people, back)
	var counter: Interactable = SceneKit.interactable(COUNTER_ACTION, COUNTER_PROMPT,
			counter_at + Vector3(0, 1.1, 0), Vector3(2.8, 1.4, 1.8))
	counter.name = "Vendor"
	counter.set_meta(BuildingBuilder.REF_META, building.ref)
	interior.add_child(counter)
	for z: float in [back + 2.0, back + inner.y * 0.65]:
		InteriorShell.place(interior, props, &"ceiling_lamp", Vector3(0, ceiling - 0.05, z), 0.0)
	InteriorShell.light(interior, "ShopLight", Vector3(0, ceiling - 0.4, 0), LIGHT_COLOR, 1.6,
			maxf(inner.x, inner.y) * 0.9)


## Mobilier propre à la boutique (street.json) ; à défaut, des étagères de
## marchandises.
static func _furnish(parent: Node3D, building: BuildingDef, props: PropCatalog, inner: Vector2, back: float) -> void:
	if building.interior.is_empty():
		InteriorShell.place(parent, props, &"shelf_goods", Vector3(-0.8, 0, back + 0.3), 0.0)
		InteriorShell.place(parent, props, &"shelf_goods", Vector3(-inner.x * 0.5 + 0.3, 0, back + 3.6), 90.0)
		InteriorShell.place(parent, props, &"cardboard_box", Vector3(inner.x * 0.5 - 0.6, 0, back + 0.6), 15.0)
		return
	InteriorShell.furnish(parent, building.interior, props, back)
