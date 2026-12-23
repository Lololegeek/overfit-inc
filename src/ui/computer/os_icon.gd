class_name OsIcon
extends Control
## Icône d'application d'Overfit OS : une tuile arrondie en dégradé aux
## couleurs de l'appli, avec un reflet en haut et son pictogramme dessiné
## (`OsGlyphs`). Utilisée sur le bureau, dans les fenêtres, la barre des
## tâches et le menu Démarrer.

var glyph: StringName
var tint: Color = OsStyle.ACCENT


static func create(app: OsApp, side: float) -> OsIcon:
	var icon: OsIcon = OsIcon.new()
	icon.name = "Icon"
	icon.glyph = app.id
	icon.tint = app.icon_color
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var radius: int = int(s * 0.26)
	var shadow: StyleBoxFlat = StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0.0)
	shadow.shadow_color = Color(tint.darkened(0.5), 0.55)
	shadow.shadow_size = int(maxf(2.0, s * 0.08))
	shadow.shadow_offset = Vector2(0, s * 0.04)
	shadow.set_corner_radius_all(radius)
	draw_style_box(shadow, Rect2(Vector2.ZERO, Vector2(s, s)))
	var base: StyleBoxFlat = StyleBoxFlat.new()
	base.bg_color = tint.darkened(0.12)
	base.set_corner_radius_all(radius)
	base.anti_aliasing = true
	draw_style_box(base, Rect2(Vector2.ZERO, Vector2(s, s)))
	var top: StyleBoxFlat = StyleBoxFlat.new()
	top.bg_color = tint.lightened(0.12)
	top.set_corner_radius_all(radius)
	top.corner_radius_bottom_left = int(s * 0.5)
	top.corner_radius_bottom_right = int(s * 0.5)
	top.anti_aliasing = true
	draw_style_box(top, Rect2(Vector2.ZERO, Vector2(s, s * 0.62)))
	var rim: StyleBoxFlat = StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = Color(1, 1, 1, 0.28)
	rim.set_border_width_all(maxi(1, int(s * 0.02)))
	rim.set_corner_radius_all(radius)
	rim.anti_aliasing = true
	draw_style_box(rim, Rect2(Vector2.ZERO, Vector2(s, s)))
	OsGlyphs.draw(self, glyph, s, tint)
