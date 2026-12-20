class_name Fx
extends Node2D
## Pooled visual effects: pixel particle bursts, floating score text and shock rings.
## Everything is pre-allocated in _ready; spawning recycles the oldest slot, so
## effects never allocate mid-gameplay. API takes positions in meters (y up).

const BURST_POOL := 24
const TEXT_POOL := 16
const RING_POOL := 4

var _bursts: Array[CPUParticles2D] = []
var _burst_i := 0
var _texts: Array[Label] = []
var _text_life: PackedFloat32Array
var _text_i := 0
var _rings: Array[Node2D] = []
var _ring_life: PackedFloat32Array
var _ring_max: PackedFloat32Array
var _ring_col: Array[Color] = []
var _ring_i := 0
var _font: SystemFont


func _ready() -> void:
	z_index = 50
	var dot := Pix.dot()
	for i in BURST_POOL:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.emitting = false
		p.amount = 14
		p.lifetime = 0.7
		p.explosiveness = 0.95
		p.texture = dot
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.direction = Vector2.UP
		p.spread = 70.0
		p.scale_amount_min = 1.2
		p.scale_amount_max = 2.0
		p.local_coords = false
		add_child(p)
		_bursts.append(p)

	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Impact", "Arial"])
	_font.font_weight = 900
	_text_life.resize(TEXT_POOL)
	for i in TEXT_POOL:
		var l := Label.new()
		l.add_theme_font_override("font", _font)
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color("2a1f1a"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(200, 40)
		l.visible = false
		add_child(l)
		_texts.append(l)

	_ring_life.resize(RING_POOL)
	_ring_max.resize(RING_POOL)
	for i in RING_POOL:
		var r := Node2D.new()
		r.visible = false
		r.draw.connect(_draw_ring.bind(i))
		add_child(r)
		_rings.append(r)
		_ring_col.append(Color.WHITE)


func burst(pos: Vector2, col: Color, amount := 14, speed := 6.0, grav := -18.0) -> void:
	var p := _bursts[_burst_i]
	_burst_i = (_burst_i + 1) % BURST_POOL
	p.global_position = Tuning.px(pos)
	p.color = col
	p.amount = amount
	p.initial_velocity_min = speed * 0.6 * Tuning.PX
	p.initial_velocity_max = speed * Tuning.PX
	p.gravity = Vector2(0, -grav * Tuning.PX)
	p.restart()
	p.emitting = true


func dust(pos: Vector2) -> void:
	burst(pos + Vector2(0, 0.1), Color("e8dcc0"), 8, 2.5, -2.0)


func popup(pos: Vector2, text: String, col := Color("fff6e5")) -> void:
	var l := _texts[_text_i]
	_text_life[_text_i] = 0.9
	_text_i = (_text_i + 1) % TEXT_POOL
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.global_position = Tuning.px(pos) - Vector2(100, 20)
	l.modulate.a = 1.0
	l.visible = true


func ring(pos: Vector2, radius: float, col := Color("7fe9ff")) -> void:
	var r := _rings[_ring_i]
	_ring_life[_ring_i] = 0.45
	_ring_max[_ring_i] = radius * Tuning.PX
	_ring_col[_ring_i] = col
	_ring_i = (_ring_i + 1) % RING_POOL
	r.global_position = Tuning.px(pos)
	r.visible = true
	r.queue_redraw()


func _draw_ring(i: int) -> void:
	var t := 1.0 - _ring_life[i] / 0.45
	var rad := lerpf(8.0, _ring_max[i], t)
	var c := _ring_col[i]
	c.a = 1.0 - t
	_rings[i].draw_arc(Vector2.ZERO, rad, 0.0, TAU, 48, c, 6.0 * (1.0 - t) + 2.0)
	_rings[i].draw_arc(Vector2.ZERO, rad * 0.82, 0.0, TAU, 48, Color(1, 1, 1, c.a * 0.5), 2.0)


func _process(delta: float) -> void:
	for i in TEXT_POOL:
		if _text_life[i] <= 0.0:
			continue
		_text_life[i] -= delta
		var l := _texts[i]
		l.position.y -= delta * 2.2 * Tuning.PX
		l.modulate.a = clampf(_text_life[i] / 0.4, 0.0, 1.0)
		if _text_life[i] <= 0.0:
			l.visible = false
	for i in RING_POOL:
		if _ring_life[i] <= 0.0:
			continue
		_ring_life[i] -= delta
		_rings[i].queue_redraw()
		if _ring_life[i] <= 0.0:
			_rings[i].visible = false
