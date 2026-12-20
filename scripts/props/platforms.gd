class_name MovingPlatform
extends AnimatableBody2D
## Ping-pong platform. sync_to_physics lets riders inherit its motion.
## Def is in meters; `size_m` is the platform's width x thickness.

var axis := Vector2.RIGHT     ## meters, y up
var travel := 3.0
var speed := 2.0
var _origin := Vector2.ZERO   ## meters, platform centre
var _t := 0.0


func setup(def: Dictionary, size_m: Vector2, tex: Texture2D) -> void:
	_origin = Vector2(def["x"], float(def["y"]) - size_m.y * 0.5)
	position = Tuning.px(_origin)
	var mv: Dictionary = def["move"]
	axis = Vector2.RIGHT if mv.get("axis", "x") == "x" else Vector2.UP
	travel = mv.get("range", 3.0)
	speed = mv.get("speed", 2.0)
	_t = mv.get("phase", 0.0)
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	var size_px := size_m * Tuning.PX
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size_px
	cs.shape = box
	add_child(cs)
	var vis := Tiled.new().setup(size_px, tex, null, false)
	vis.position = -size_px * 0.5
	add_child(vis)


func _physics_process(delta: float) -> void:
	_t += delta
	var w := speed / maxf(travel, 0.1)
	position = Tuning.px(_origin + axis * sin(_t * w) * travel)
