class_name PitShade
extends Node2D
## Dark band drawn behind the ground strip so bottomless pits read as drops
## instead of showing the backdrop's own floor. Fades in over its top edge.

var rect := Rect2()


func setup(r: Rect2) -> PitShade:
	rect = r
	z_index = -5
	queue_redraw()
	return self


func _draw() -> void:
	var col := Color(0.06, 0.05, 0.08)
	for i in 6:
		draw_rect(Rect2(rect.position.x, rect.position.y + i * 6.0, rect.size.x, 6.0), Color(col, 0.15 + i * 0.12))
	draw_rect(Rect2(rect.position.x, rect.position.y + 36.0, rect.size.x, rect.size.y - 36.0), Color(col, 0.92))
