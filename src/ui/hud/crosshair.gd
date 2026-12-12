extends Control
## Réticule discret au centre de l'écran : un point cerclé.

const RADIUS: float = 2.5
const OUTLINE: float = 1.5


func _draw() -> void:
	var center: Vector2 = size / 2.0
	draw_circle(center, RADIUS + OUTLINE, Color(0, 0, 0, 0.45))
	draw_circle(center, RADIUS, Color(1, 1, 1, 0.9))
