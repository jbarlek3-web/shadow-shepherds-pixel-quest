class_name Goal
extends Node2D
## End-of-level flagpole topped with a golden bone, a fire hydrant at its base.
## The higher the player grabs the pole, the bigger the bonus.

const POLE_H := 9.0

var level: Node
var reached := false
var _flag := Sprite2D.new()
var _area := Area2D.new()
var _lower_t := -1.0
var _t := 0.0
var _bone := Sprite2D.new()


func setup(x: float, y: float, lvl: Node) -> void:
	level = lvl
	position = Tuning.px(Vector2(x, y))


func pos_m() -> Vector2:
	return Tuning.m(global_position)


func _ready() -> void:
	z_index = 2
	var hyd := Sprite2D.new()
	hyd.texture = Pix.hydrant()
	hyd.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hyd.centered = false
	hyd.scale = Vector2.ONE * Pix.SCALE
	hyd.position = Vector2(0.9 * Tuning.PX, -18 * Pix.SCALE)
	add_child(hyd)
	_flag.texture = Pix.flag(Color("3b2f2a"), "goal")
	_flag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flag.centered = false
	_flag.scale = Vector2(-1, 1) * Pix.SCALE * 1.4
	_flag.position = Vector2(-5, -(POLE_H - 0.5) * Tuning.PX)
	_flag.modulate = Color(1, 1, 1)
	add_child(_flag)
	_bone.texture = Pix.bone(false)
	_bone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bone.scale = Vector2.ONE * Pix.SCALE
	_bone.modulate = Color(1.0, 0.85, 0.3)
	_bone.position = Vector2(0, -(POLE_H + 0.4) * Tuning.PX)
	add_child(_bone)
	_area.collision_layer = 0
	_area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(0.9, POLE_H + 6.0) * Tuning.PX
	cs.shape = box
	cs.position.y = -(POLE_H + 6.0) * 0.5 * Tuning.PX
	_area.add_child(cs)
	add_child(_area)
	_area.body_entered.connect(_on_enter)


func _draw() -> void:
	var h := POLE_H * Tuning.PX
	draw_rect(Rect2(-6, -h, 12, h), Pix.OUT)
	draw_rect(Rect2(-3, -h + 3, 6, h - 3), Color("e8e1d4"))
	draw_rect(Rect2(-3, -h + 3, 2, h - 3), Color("ffffff"))
	draw_rect(Rect2(-14, -12, 28, 12), Pix.OUT)
	draw_rect(Rect2(-11, -9, 22, 6), Color("8d8d97"))


func _process(delta: float) -> void:
	_t += delta
	_bone.rotation = sin(_t * 2.0) * 0.2
	_bone.position.y = -(POLE_H + 0.4) * Tuning.PX + sin(_t * 3.0) * 4.0
	if _lower_t >= 0.0:
		_lower_t += delta
		_flag.position.y = -lerpf(POLE_H - 0.5, 1.6, clampf(_lower_t / 1.2, 0.0, 1.0)) * Tuning.PX
		if _lower_t > 1.2:
			_lower_t = -1.0


func _on_enter(body: Node2D) -> void:
	if reached or not (body is Player):
		return
	var p := body as Player
	if p.state == Player.State.DEAD:
		return
	reached = true
	var h := clampf((p.pos_m().y - pos_m().y) / POLE_H, 0.0, 1.0)
	var bonus := 100
	for step in [[0.95, 5000], [0.75, 2000], [0.5, 800], [0.25, 400], [0.1, 200]]:
		if h >= step[0]:
			bonus = step[1]
			break
	level.goal_reached(bonus)
	_lower_t = 0.0
