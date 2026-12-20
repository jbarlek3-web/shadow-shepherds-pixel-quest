class_name Backdrop
extends CanvasLayer
## Painted parallax backdrop. The strip is pre-mirrored so it tiles seamlessly;
## two copies leapfrog as the camera scrolls. Scrolls slower than the world
## (SCROLL_X) and barely moves vertically, so it reads as far away.
## Sized from the live viewport so it fills portrait and landscape screens:
## the painting's floor lines up a little below the gameplay floor line.

const SCROLL_X := 0.22
const SCROLL_Y := 0.05

var _root := Node2D.new()
var _tiles: Array[Sprite2D] = []
var _tex: Texture2D
var _w := 0.0
var _fit_key := Vector2.ZERO


func setup(bg_name: String, tint := Color(1, 1, 1)) -> Backdrop:
	layer = -10
	add_child(_root)
	_tex = Art.backdrop(bg_name)
	for i in 2:
		var s := Sprite2D.new()
		s.texture = _tex
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.modulate = tint
		_root.add_child(s)
		_tiles.append(s)
	_fit(720.0, 0.8)
	return self


func _fit(view_h: float, ground_frac: float) -> void:
	_fit_key = Vector2(view_h, ground_frac)
	var k := (view_h * ground_frac + 200.0) / float(_tex.get_height())
	_w = _tex.get_width() * k
	for s in _tiles:
		s.scale = Vector2(k, k)


## `cam` is the camera centre in world pixels; `floor_ref_y` the camera y when the
## dog stands on the y = 0 floor.
func track(cam: Vector2, floor_ref_y: float, view_h: float, ground_frac: float) -> void:
	if _fit_key != Vector2(view_h, ground_frac):
		_fit(view_h, ground_frac)
	var ox := fposmod(-cam.x * SCROLL_X, _w)
	_tiles[0].position = Vector2(ox - _w, 0)
	_tiles[1].position = Vector2(ox, 0)
	var dy := (cam.y - floor_ref_y) * SCROLL_Y
	_root.position.y = clampf(-40.0 - dy, -60.0, 0.0)
