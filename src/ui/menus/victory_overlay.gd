class_name VictoryOverlay
extends CanvasLayer
## Écran de victoire : Overfit Inc. finit une saison numéro 1 mondial, ou se
## fait racheter par un géant (la fin « Vendu ! »). On peut continuer en mode
## libre ou recommencer.

signal continue_requested
signal restart_requested

const WIN_TITLE: String = "Numéro 1 mondial"
const EXIT_TITLE: String = "Vendu !"
const WIN_CONTINUE: String = "Continuer en mode libre"
const EXIT_CONTINUE: String = "Rester comme consultant·e (mode libre)"

var _title: Label
var _summary: Label
var _career: VBoxContainer
var _keep_going: Button


## Trophée pour la victoire, billet de banque pour la vente.
var _medal: OsGlyphBadge


func _init() -> void:
	name = "VictoryOverlay"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_child(TitleBackdrop.new())
	add_child(EndingConfetti.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.glass(22, 28, UiKit.GLASS, Color(UiKit.GOLD, 0.5)))
	center.add_child(card)
	var rows: VBoxContainer = OsStyle.column(14)
	rows.custom_minimum_size = Vector2(660, 0)
	card.add_child(rows)
	var medal: CenterContainer = CenterContainer.new()
	_medal = OsGlyphBadge.create(&"leaderboard", UiKit.GOLD, 110)
	medal.add_child(_medal)
	rows.add_child(medal)
	_title = UiKit.label(WIN_TITLE, 52, UiKit.GOLD, UiKit.FONT_BLACK)
	_title.name = "VictoryTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_title)
	_summary = OsStyle.label("", OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_summary)
	_career = OsStyle.column(0)
	rows.add_child(_career)
	_keep_going = UiKit.menu_button(WIN_CONTINUE, true)
	_keep_going.name = "ContinueButton"
	_keep_going.pressed.connect(func() -> void:
		visible = false
		continue_requested.emit())
	rows.add_child(_keep_going)
	var restart: Button = UiKit.menu_button("Nouvelle partie", false, 44)
	restart.name = "RestartButton"
	restart.pressed.connect(func() -> void: restart_requested.emit())
	rows.add_child(restart)


func show_victory(company: Company, day: int) -> void:
	_title.text = WIN_TITLE
	_keep_going.text = WIN_CONTINUE
	_set_medal(&"leaderboard")
	_summary.text = "Jour %d : Overfit Inc. finit la saison en tête du classement général, devant ClosedMind et tous les grands labos.\n\nCommuniqué officiel : « Nous avons atteint l'AGI. » (Annonce Générée Incorrectement.) Le garage, lui, est toujours un garage." % [day + 1]
	_fill_career(company)
	visible = true


## Fin « Vendu ! » : un géant a racheté Overfit Inc.
func show_exit(company: Company, settings: AcquisitionSettings, day: int) -> void:
	var buyer: AcquisitionBuyer = settings.find_buyer(company.acquisitions.sold_to)
	var buyer_name: String = buyer.name if buyer != null else "un géant de l'IA"
	_title.text = EXIT_TITLE
	_keep_going.text = EXIT_CONTINUE
	_set_medal(&"bank")
	_summary.text = "Jour %d : Overfit Inc. est rachetée par %s. Votre part : %s.\n\nLe garage devient « Campus Innovation Overfit by %s ». Le canapé reste. Personne n'a jamais su pourquoi." % [
			day + 1, buyer_name, Money.format(company.acquisitions.sold_share_cents), buyer_name]
	_fill_career(company, "Votre trésorerie, du garage jusqu'au chèque")
	visible = true


func title_text() -> String:
	return _title.text


func _set_medal(glyph_id: StringName) -> void:
	_medal.glyph = glyph_id
	_medal.queue_redraw()


func _fill_career(company: Company, caption: String = "Votre trésorerie, du garage au sommet") -> void:
	for child: Node in _career.get_children():
		child.queue_free()
	_career.add_child(CareerCard.build(CareerSummary.of(company), UiKit.GOLD))
	_career.add_child(EndingChart.build(company, UiKit.GOLD, caption))


func summary_text() -> String:
	return _summary.text
