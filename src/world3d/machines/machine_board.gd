class_name MachineBoard
extends Node3D
## Écran de bord accroché au mur du fond du garage, au-dessus du bureau : les
## agents IA au travail, les abonnés des assistants, les gadgets vendus et les
## robots au travail, en direct, avec les recettes de la veille. Il s'allume
## avec la première de ces activités. Enfant du garage : positions dans son
## repère, écran tourné vers la pièce (+z).

const CENTER: Vector3 = Vector3(0.6, 1.86, -3.46)
const SIZE: Vector2 = Vector2(1.36, 0.74)
const SCREEN: Color = Color(0.03, 0.03, 0.07)
const GLOW: Color = Color(0.6, 0.55, 1.0)
## Une ligne par activité : libellé et couleur de son appli.
const ROWS: Array[Array] = [
	[&"agents", "Agents IA", Color(0.55, 0.92, 0.7)],
	[&"assistants", "Assistants", Color(0.98, 0.55, 0.75)],
	[&"gadgets", "Gadgets", Color(0.6, 0.75, 1.0)],
	[&"robots", "Robots", Color(1.0, 0.72, 0.35)],
]

var _signature: String = ""


func _init() -> void:
	name = "MachineBoard"


func sync(company: Company) -> void:
	var values: Dictionary[StringName, String] = values_of(company)
	var parts: PackedStringArray = []
	for key: StringName in values:
		parts.append("%s=%s" % [key, values[key]])
	var signature: String = "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if values.is_empty():
		return
	_build(values)


## Ce que l'écran affiche (vide tant qu'aucune activité n'a commencé).
static func values_of(company: Company) -> Dictionary[StringName, String]:
	var values: Dictionary[StringName, String] = {}
	var started: bool = company.agents.next_id() > 1 or company.store.next_assistant_id > 1 \
			or company.store.next_gadget_id > 1 or company.robots.next_id() > 1
	if not started:
		return values
	values[&"agents"] = _count(company.agents.active_count(), "au travail") if company.agents.next_id() > 1 else ""
	values[&"assistants"] = _count(company.store.subscribers(), "abonné") if company.store.next_assistant_id > 1 else ""
	values[&"gadgets"] = _count(company.store.gadgets_sold(), "vendu") if company.store.next_gadget_id > 1 else ""
	values[&"robots"] = _count(company.robots.units_total(), "au travail") if company.robots.next_id() > 1 else ""
	var income: int = company.robots.daily_revenue_cents() + company.store.daily_revenue_cents()
	values[&"income"] = Money.format_signed(income)
	return values


func shown() -> bool:
	return get_child_count() > 0


func line_text(key: StringName) -> String:
	var label: Label3D = get_node_or_null("Value_%s" % key) as Label3D
	return label.text if label != null else ""


func _build(values: Dictionary[StringName, String]) -> void:
	var frame: MeshInstance3D = MeshInstance3D.new()
	frame.mesh = MeshCache.mesh(&"box", Vector3(SIZE.x + 0.05, SIZE.y + 0.05, 0.035))
	frame.material_override = MeshCache.material(Color(0.12, 0.12, 0.15))
	frame.position = CENTER + Vector3(0, 0, -0.005)
	add_child(frame)
	var screen: MeshInstance3D = MeshInstance3D.new()
	screen.mesh = MeshCache.mesh(&"box", Vector3(SIZE.x, SIZE.y, 0.01))
	screen.material_override = MeshCache.material(SCREEN, 0.6)
	screen.position = CENTER + Vector3(0, 0, 0.016)
	add_child(screen)
	add_child(AppShortcut.create(&"bank", "Voir les chiffres dans la Banque", CENTER + Vector3(0, 0, 0.05), Vector3(SIZE.x, SIZE.y, 0.1)))
	var top: float = CENTER.y + SIZE.y * 0.5 - 0.08
	var left: float = CENTER.x - SIZE.x * 0.5 + 0.07
	var right: float = CENTER.x + SIZE.x * 0.5 - 0.07
	var z: float = CENTER.z + 0.024
	add_child(_text("Header", "OVERFIT · EN DIRECT", Vector3(left, top, z), GLOW, 34, HORIZONTAL_ALIGNMENT_LEFT))
	add_child(_text("Dot", "●", Vector3(right, top, z), Color(1.0, 0.35, 0.35), 30, HORIZONTAL_ALIGNMENT_RIGHT))
	var y: float = top - 0.13
	for row: Array in ROWS:
		var key: StringName = row[0]
		var value: String = values.get(key, "")
		var tint: Color = row[2] if not value.is_empty() else Color(1, 1, 1, 0.3)
		add_child(_text("Name_%s" % key, row[1], Vector3(left, y, z), tint, 30, HORIZONTAL_ALIGNMENT_LEFT))
		add_child(_text("Value_%s" % key, value if not value.is_empty() else "pas encore", Vector3(right, y, z),
				Color(0.94, 0.95, 0.97) if not value.is_empty() else Color(1, 1, 1, 0.3), 30, HORIZONTAL_ALIGNMENT_RIGHT))
		y -= 0.105
	add_child(_text("Value_income", "Hier : %s" % values.get(&"income", ""), Vector3(right, y - 0.01, z),
			Color(0.45, 0.85, 0.55), 28, HORIZONTAL_ALIGNMENT_RIGHT))


static func _text(node_name: String, text: String, at: Vector3, color: Color, size: int,
		align: HorizontalAlignment) -> Label3D:
	var label: Label3D = Label3D.new()
	label.name = node_name
	label.text = text
	label.font_size = size
	label.pixel_size = 0.0017
	label.outline_size = 0
	label.modulate = color
	# Aligné à gauche, le texte part du point ; à droite, il s'y arrête.
	label.horizontal_alignment = align
	label.position = at
	return label


static func _count(value: int, word: String) -> String:
	var plural: bool = value > 1 and word != "au travail"
	return "%s %s%s" % [_grouped(value), word, "s" if plural else ""]


static func _grouped(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = " " + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out
