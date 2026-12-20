class_name Tiled
extends Node2D
## Draws a rectangle tiled with pixel textures at Pix.SCALE (one draw call per strip).
## `top` is drawn once along the upper edge, `body` fills the rest; an ink outline
## frames the sides so ledges read clearly against busy backdrops.

var size_px := Vector2(48, 48)
var top: Texture2D
var body: Texture2D
var outline := true


func setup(rect_size_px: Vector2, top_tex: Texture2D, body_tex: Texture2D = null, draw_outline := true) -> Tiled:
	size_px = rect_size_px
	top = top_tex
	body = body_tex
	outline = draw_outline
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	queue_redraw()
	return self


func _draw() -> void:
	var k := Pix.SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var w := size_px.x / k
	var h := size_px.y / k
	var top_h := 0.0
	if top:
		top_h = minf(top.get_height(), h)
		draw_texture_rect(top, Rect2(0, 0, w, top_h), true)
	if body and h > top_h:
		# continue the body pattern seamlessly below the cap
		draw_texture_rect_region(body, Rect2(0, top_h, w, h - top_h), Rect2(0, top_h, w, h - top_h))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if outline:
		var c := Pix.OUT
		draw_rect(Rect2(0, 0, 3, size_px.y), c)
		draw_rect(Rect2(size_px.x - 3, 0, 3, size_px.y), c)
