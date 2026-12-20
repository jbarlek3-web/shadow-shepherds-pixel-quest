class_name CrumblePlatform
extends StaticBody2D
## Rickety planks: shake when stood on, drop, then respawn.

enum S { IDLE, SHAKING, FALLEN }

const THICK := 0.5

var _state := S.IDLE
var _t := 0.0
var _vis: Tiled
var _cs: CollisionShape2D
var _rest := Vector2.ZERO


func setup(def: Dictionary) -> void:
	var w: float = def["w"]
	position = Tuning.px(Vector2(def["x"], float(def["y"]) - THICK * 0.5))
	collision_layer = 1
	collision_mask = 0
	var size_px := Vector2(w, THICK) * Tuning.PX
	_cs = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size_px
	_cs.shape = box
	add_child(_cs)
	_vis = Tiled.new().setup(size_px, Pix.platform("crumble"), null, true)
	_rest = -size_px * 0.5
	_vis.position = _rest
	add_child(_vis)
	set_physics_process(false)


func stood_on(_p: Node = null) -> void:
	if _state == S.IDLE:
		_state = S.SHAKING
		_t = 0.0
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		S.SHAKING:
			_vis.position.x = _rest.x + sin(_t * 70.0) * 3.0
			if _t > Tuning.CRUMBLE_DELAY:
				_state = S.FALLEN
				_t = 0.0
				_cs.set_deferred("disabled", true)
				Sfx.play("crumble")
		S.FALLEN:
			_vis.position.y += delta * (4.0 + _t * 20.0) * Tuning.PX
			_vis.rotation += delta * 0.8
			_vis.modulate.a = maxf(0.0, 1.0 - _t)
			if _t > Tuning.CRUMBLE_RESPAWN:
				_state = S.IDLE
				_vis.position = _rest
				_vis.rotation = 0.0
				_vis.modulate.a = 1.0
				_cs.set_deferred("disabled", false)
				set_physics_process(false)
