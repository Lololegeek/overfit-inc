class_name ChalkTodo
extends Node3D
## La liste écrite à la craie sur le tableau noir du garage, posée à plat sur
## l'ardoise. Pendant le prologue, ses étapes (cochées au fil de l'eau) ; ensuite,
## l'objectif en cours, le prochain niveau et les éternelles corvées. Enfant du
## garage : positions dans son repère.

## Coin haut gauche de la zone d'écriture et repère de l'ardoise (penchée en
## arrière de 12° sur le chevalet, face à la pièce).
const ORIGIN: Vector3 = Vector3(-1.16, 1.368, -3.019)
const BOARD_UP: Vector3 = Vector3(0.0, 0.978, -0.208)
const BOARD_NORMAL: Vector3 = Vector3(0.0, 0.208, 0.978)
const WIDTH_M: float = 0.65
const PIXEL: float = 0.0011
const CHALK: Color = Color(0.94, 0.94, 0.9, 0.9)
const FONT: FontFile = preload("res://assets/fonts/Inter-Medium.otf")
const FONT_TITLE: FontFile = preload("res://assets/fonts/Inter-Bold.otf")
const CHORES: PackedStringArray = ["Payer le loyer de Mamie", "Rendre la RX 6600 à Kévin", "AGI (vendredi)"]

var _title: Label3D
var _list: Label3D
var _signature: String = ""


func _init() -> void:
	name = "ChalkTodo"
	transform = Transform3D(Basis(Vector3.RIGHT, BOARD_UP, BOARD_NORMAL), ORIGIN)
	_title = _label("Title", FONT_TITLE, 64)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector3(WIDTH_M * 0.5, 0.0, 0.0)
	_list = _label("List", FONT, 40)
	_list.position = Vector3(0.0, -0.11, 0.0)
	_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list.width = WIDTH_M / PIXEL
	_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func sync(company: Company) -> void:
	var title: String = title_of(company)
	var lines: String = "\n".join(lines_of(company))
	if title + lines == _signature:
		return
	_signature = title + lines
	_title.text = title
	_list.text = lines


func title_text() -> String:
	return _title.text


func list_text() -> String:
	return _list.text


static func title_of(company: Company) -> String:
	return "PROLOGUE" if _in_prologue(company) else "TODO"


## Lignes du tableau, du haut vers le bas.
static func lines_of(company: Company) -> PackedStringArray:
	var lines: PackedStringArray = []
	if company == null:
		return CHORES
	if _in_prologue(company):
		var steps: Array[PrologueStep] = company.data.prologue.steps
		for i: int in steps.size():
			var mark: String = "✓" if i < company.prologue.step else ("→" if i == company.prologue.step else "·")
			lines.append("%s %s" % [mark, steps[i].board])
		return lines
	if not company.sandbox:
		var goal: GoalDef = company.goals.current(company.data.goals)
		if goal != null:
			lines.append("→ %s" % goal.title)
		var next: int = CompanyLevel.level(company) + 1
		if next <= company.data.levels.size():
			lines.append("→ Passer niveau %d" % next)
	for chore: String in CHORES:
		lines.append("· %s" % chore)
	return lines


static func _in_prologue(company: Company) -> bool:
	return company != null and company.prologue.is_active() and not company.sandbox and company.data.prologue != null


func _label(node_name: String, font: FontFile, font_size: int) -> Label3D:
	var label: Label3D = Label3D.new()
	label.name = node_name
	label.font = font
	label.font_size = font_size
	label.pixel_size = PIXEL
	label.modulate = CHALK
	label.outline_size = 0
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.double_sided = false
	label.shaded = false
	add_child(label)
	return label
