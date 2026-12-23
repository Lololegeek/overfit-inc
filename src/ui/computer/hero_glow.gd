class_name HeroGlow
extends Control
## Fond décoratif des en-têtes d'applis : un dégradé diagonal et deux grands
## halos de la couleur de l'appli, plus une grille de points très discrète.
## Dessiné, sans texture, pour rester léger sur le web et le téléphone.

var tint: Color = OsStyle.ACCENT


static func create(color: Color) -> HeroGlow:
	var glow: HeroGlow = HeroGlow.new()
	glow.name = "Glow"
	glow.tint = color
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.resized.connect(glow.queue_redraw)
	return glow


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return
	var steps: int = 12
	for i: int in steps:
		var t: float = float(i) / steps
		var band: PackedVector2Array = PackedVector2Array([
			Vector2(w * t, 0), Vector2(w * (t + 1.0 / steps), 0),
			Vector2(w * (t + 1.0 / steps) - h * 0.6, h), Vector2(w * t - h * 0.6, h)])
		draw_colored_polygon(band, Color(tint, 0.16 * (1.0 - t)))
	for ring: int in 6:
		draw_circle(Vector2(w - h * 0.35, h * 0.1), h * (0.9 - ring * 0.12), Color(tint, 0.035))
	for ring: int in 4:
		draw_circle(Vector2(w * 0.55, h * 1.1), h * (0.6 - ring * 0.12), Color(tint.lightened(0.3), 0.03))
	var dot: Color = Color(1, 1, 1, 0.05)
	var gap: float = 18.0
	var x: float = w * 0.6
	while x < w:
		var y: float = 10.0
		while y < h:
			draw_circle(Vector2(x, y), 1.2, dot)
			y += gap
		x += gap
