class_name LeaderboardPodium
extends HBoxContainer
## Podium des trois premiers d'un classement : marches or, argent, bronze
## (le premier au milieu, plus haut), avatar, nom et score de chacun.

const STEP_COLORS: Array[Color] = [Color(0.98, 0.78, 0.3), Color(0.78, 0.82, 0.9), Color(0.85, 0.55, 0.35)]
const STEP_HEIGHTS: Array[float] = [118.0, 86.0, 66.0]


static func build(entries: Array[LeaderboardEntry]) -> LeaderboardPodium:
	var podium: LeaderboardPodium = LeaderboardPodium.new()
	podium.name = "Podium"
	podium.alignment = BoxContainer.ALIGNMENT_CENTER
	podium.add_theme_constant_override("separation", 10)
	for place: int in [1, 0, 2]:
		if place < entries.size():
			podium.add_child(_place(place, entries[place]))
	return podium


static func _place(place: int, entry: LeaderboardEntry) -> VBoxContainer:
	var column: VBoxContainer = OsStyle.column(6)
	column.custom_minimum_size = Vector2(170, 0)
	column.alignment = BoxContainer.ALIGNMENT_END
	column.size_flags_vertical = Control.SIZE_SHRINK_END
	var color: Color = STEP_COLORS[place]
	var avatar_box: CenterContainer = CenterContainer.new()
	avatar_box.add_child(OsAvatar.create(entry.company_name, 66 if place == 0 else 54, OsStyle.ACCENT if entry.is_player else Color(0, 0, 0, 0)))
	column.add_child(avatar_box)
	var who: Label = OsStyle.label(entry.company_name, OsStyle.SIZE_BODY, OsStyle.ACCENT.lightened(0.3) if entry.is_player else OsStyle.TEXT)
	who.add_theme_font_override("font", UiKit.FONT_BOLD)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.clip_text = true
	column.add_child(who)
	var model: Label = OsStyle.label(entry.model_name, OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED)
	model.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	model.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	model.clip_text = true
	column.add_child(model)
	var step: PanelContainer = PanelContainer.new()
	step.custom_minimum_size = Vector2(0, STEP_HEIGHTS[place])
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(color, 0.22)
	box.border_color = Color(color, 0.85)
	box.border_width_top = 4
	box.corner_radius_top_left = 12
	box.corner_radius_top_right = 12
	box.shadow_color = Color(color, 0.2)
	box.shadow_size = 10
	step.add_theme_stylebox_override("panel", box)
	var inside: VBoxContainer = OsStyle.column(0)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	step.add_child(inside)
	var rank: Label = OsStyle.label(str(place + 1), OsStyle.SIZE_HERO + 6, color)
	rank.add_theme_font_override("font", UiKit.FONT_BLACK)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(rank)
	var score: Label = OsStyle.label("%.1f" % entry.score, OsStyle.SIZE_SMALL, OsStyle.TEXT)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(score)
	column.add_child(step)
	return column
