class_name HudIcons
extends Control
## Vector-drawn HUD icons (hearts, shield, dog tags) — no textures or glyph fonts needed.

enum Mode { HEARTS, TAGS }

var mode := Mode.HEARTS
var filled := 0
var total := 3
var shield := false

const OUTLINE := Color("3b2f2a")


func set_values(f: int, t: int, s := false) -> void:
	if f == filled and t == total and s == shield:
		return
	filled = f
	total = t
	shield = s
	queue_redraw()


func _draw() -> void:
	var step := 40.0
	for i in total:
		var c := Vector2(18.0 + i * step, size.y * 0.5)
		if mode == Mode.HEARTS:
			_heart(c, 14.0, Color("ff3b5c") if i < filled else Color("5a4a46"))
		else:
			_tag(c, 13.0, i < filled)
	if mode == Mode.HEARTS and shield:
		var c2 := Vector2(18.0 + total * step, size.y * 0.5)
		draw_circle(c2, 15.0, OUTLINE)
		draw_circle(c2, 12.0, Color("4aa3ff"))
		draw_circle(c2 + Vector2(0, 7), 4.0, Color("ffd54a"))


func _heart(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t := float(i) / 32.0 * TAU
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(c + Vector2(x, y) * (r / 16.0))
	var outline := PackedVector2Array()
	for p in pts:
		outline.append(c + (p - c) * 1.22)
	draw_colored_polygon(outline, OUTLINE)
	draw_colored_polygon(pts, col)


func _tag(c: Vector2, r: float, got: bool) -> void:
	draw_circle(c, r + 3.0, OUTLINE)
	draw_circle(c, r, Color("ffcf33") if got else Color("5a4a46"))
	if got:
		draw_circle(c + Vector2(-3, -3), r * 0.3, Color("fff3c0"))
