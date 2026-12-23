class_name OsMeter
extends VBoxContainer
## Jauge horizontale : une légende à gauche, la valeur à droite, une barre
## arrondie qui se remplit dessous. La couleur passe à l'orange puis au rouge
## quand `warn_at` puis `danger_at` sont dépassés (désactivé à 0).


static func create(caption: String, value_text: String, ratio: float, color: Color = OsStyle.ACCENT,
		warn_at: float = 0.0, danger_at: float = 0.0) -> OsMeter:
	var meter: OsMeter = OsMeter.new()
	meter.add_theme_constant_override("separation", 4)
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tint: Color = color
	if danger_at > 0.0 and ratio >= danger_at:
		tint = OsStyle.DANGER
	elif warn_at > 0.0 and ratio >= warn_at:
		tint = OsStyle.WARNING
	var top: HBoxContainer = OsStyle.row(8)
	top.add_child(OsStyle.label(caption, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	top.add_child(OsStyle.spacer())
	var value: Label = OsStyle.label(value_text, OsStyle.SIZE_SMALL, tint.lightened(0.2))
	value.add_theme_font_override("font", UiKit.FONT_BOLD)
	value.name = "Value"
	top.add_child(value)
	meter.add_child(top)
	meter.add_child(MeterBar.create(ratio, tint))
	return meter
