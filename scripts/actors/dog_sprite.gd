class_name DogSprite
extends Node2D
## Animated dog built from the pixel sprite frames (idle, run1, run2, jump, bark).
## Two run frames are brought to life with procedural motion: a gallop bob, body
## tilt from vertical speed, squash & stretch on take-off/landing, and a pooled
## after-image trail for the dash. Node origin = between the dog's feet.
## Poses: normal | dash | pound | dead | sit

const GHOSTS := 5

var pose := "normal"
var facing := 1.0
var spec: Dictionary

var _frames := {}
var _k := 1.0
var _squash_node := Node2D.new()
var _tilt := Node2D.new()
var _spr := Sprite2D.new()
var _height := 80.0
var _phase := 0.0
var _t := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _bark_t := 0.0
var _glow := 0.0
var _trail_on := false
var _trail_t := 0.0
var _ghosts: Array[Sprite2D] = []
var _ghost_life := PackedFloat32Array()
var _ghost_i := 0
var spin := 0.0          ## extra rotation (death tumble), radians


func _init(s: Dictionary = {}) -> void:
	if not s.is_empty():
		spec = s


func _ready() -> void:
	add_child(_squash_node)
	_squash_node.add_child(_tilt)
	_tilt.add_child(_spr)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_spr.centered = true
	_ghost_life.resize(GHOSTS)
	for i in GHOSTS:
		var g := Sprite2D.new()
		g.top_level = true
		g.visible = false
		g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		g.z_index = -1
		add_child(g)
		_ghosts.append(g)
	if not spec.is_empty():
		apply_spec(spec)


func apply_spec(s: Dictionary) -> void:
	spec = s
	if not is_inside_tree():
		return
	var base: String = s["sprite"]
	for f in ["idle", "run1", "run2", "jump", "bark"]:
		_frames[f] = Art.sprite("%s_%s" % [base, f])
	var idle: Texture2D = _frames["idle"]
	_k = float(s["length"]) * Tuning.PX / idle.get_width()
	_height = idle.get_height() * _k
	_tilt.position = Vector2(0, -_height * 0.5)
	_spr.position = Vector2(0, _height * 0.5)
	_set_frame("idle")
	_glow = 0.0
	_trail_on = false


func _set_frame(f: String) -> void:
	var tex: Texture2D = _frames[f]
	if _spr.texture != tex:
		_spr.texture = tex
		_spr.offset = Vector2(0, -tex.get_height() * 0.5)


func kick_squash(amount: float) -> void:
	_squash_v += amount * 14.0


func bark() -> void:
	_bark_t = 0.38
	_glow = 1.0
	kick_squash(0.12)


func set_aura_boost(on: bool) -> void:
	_trail_on = on
	if on:
		_glow = 1.0


## vel in meters/s (y up)
func animate(delta: float, vel: Vector2, on_floor: bool) -> void:
	_t += delta
	_bark_t -= delta
	# spring-damper squash
	_squash_v += (-_squash * 180.0 - _squash_v * 16.0) * delta
	_squash += _squash_v * delta
	var sq := clampf(_squash, -0.35, 0.35)

	var frame := "idle"
	var rot := 0.0
	var bob := 0.0
	var stretch := Vector2.ONE
	match pose:
		"dash":
			frame = "run2"
			stretch = Vector2(1.22, 0.86)
		"pound":
			frame = "jump"
			rot = facing * 1.05
			stretch = Vector2(0.9, 1.1)
		"dead":
			frame = "jump"
		"sit":
			frame = "idle"
			stretch.y = 1.0 + sin(_t * 2.6) * 0.012
		_:
			if not on_floor:
				frame = "jump"
				rot = -facing * clampf(vel.y * 0.028, -0.42, 0.32)
			elif absf(vel.x) > 0.6:
				_phase += delta * (2.2 + absf(vel.x) * 0.55)
				var ph := fmod(_phase, 1.0)
				frame = "run1" if ph < 0.5 else "run2"
				bob = -absf(sin(_phase * TAU)) * 4.0
				rot = -facing * sin(_phase * TAU) * 0.035
			else:
				_phase = 0.0
				stretch.y = 1.0 + sin(_t * 3.0) * 0.015
	if _bark_t > 0.0 and pose != "dead":
		frame = "bark"
		stretch *= 1.0 + sin((0.38 - _bark_t) / 0.38 * PI) * 0.06
	_set_frame(frame)

	_spr.flip_h = facing < 0.0
	_squash_node.scale = Vector2(stretch.x * (1.0 + sq), stretch.y * (1.0 - sq))
	_spr.scale = Vector2(_k, _k)
	_tilt.rotation = lerp_angle(_tilt.rotation, rot, 1.0 - exp(-18.0 * delta)) if pose != "dead" else spin
	_tilt.position.y = -_height * 0.5 + bob

	# ability glow: tint toward the dog's glow colour, decays
	if not _trail_on:
		_glow = maxf(0.0, _glow - delta * 2.5)
	var gc: Color = spec.get("glow", Color.WHITE)
	_spr.modulate = Color(1, 1, 1).lerp(Color(1.0 + gc.r * 0.6, 1.0 + gc.g * 0.6, 1.0 + gc.b * 0.6), _glow * 0.6)

	_update_trail(delta)


func _update_trail(delta: float) -> void:
	if _trail_on:
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.035
			var g := _ghosts[_ghost_i]
			_ghost_life[_ghost_i] = 0.28
			_ghost_i = (_ghost_i + 1) % GHOSTS
			g.texture = _spr.texture
			g.offset = _spr.offset
			g.flip_h = _spr.flip_h
			g.global_transform = _spr.global_transform
			g.modulate = Color(spec.get("aura", Color.BLACK), 0.7)
			g.visible = true
	for i in GHOSTS:
		if _ghost_life[i] <= 0.0:
			continue
		_ghost_life[i] -= delta
		_ghosts[i].modulate.a = maxf(0.0, _ghost_life[i] / 0.28) * 0.7
		if _ghost_life[i] <= 0.0:
			_ghosts[i].visible = false
