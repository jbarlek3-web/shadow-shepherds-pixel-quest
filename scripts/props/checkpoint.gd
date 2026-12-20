class_name Checkpoint
extends Area2D
## Food-bowl checkpoint: a paw-print pennant that runs up the pole when touched.

const POLE := 3.2

var level: Node
var active := false
var _flag := Sprite2D.new()
var _raise := 0.0


func setup(x: float, y: float, lvl: Node) -> void:
	level = lvl
	position = Tuning.px(Vector2(x, y))


func pos_m() -> Vector2:
	return Tuning.m(global_position)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = 2
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(1.2, 4.0) * Tuning.PX
	cs.shape = box
	cs.position.y = -2.0 * Tuning.PX
	add_child(cs)
	var bowl := Sprite2D.new()
	bowl.texture = Pix.bowl()
	bowl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bowl.scale = Vector2.ONE * Pix.SCALE
	bowl.position = Vector2(0.75 * Tuning.PX, -10)
	add_child(bowl)
	_flag.texture = Pix.flag(Color("9a9a9a"), "grey")
	_flag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flag.centered = false
	_flag.scale = Vector2.ONE * Pix.SCALE
	_flag.position = Vector2(4, -0.9 * Tuning.PX)
	add_child(_flag)
	body_entered.connect(_on_enter)
	set_process(false)


func _draw() -> void:
	var h := POLE * Tuning.PX
	draw_rect(Rect2(-5, -h, 10, h), Pix.OUT)
	draw_rect(Rect2(-2, -h + 3, 4, h - 3), Color("e8e1d4"))
	draw_rect(Rect2(-8, -h - 8, 16, 12), Pix.OUT)
	draw_rect(Rect2(-5, -h - 5, 10, 6), Color("f2b630"))


func _on_enter(body: Node2D) -> void:
	if active or not (body is Player):
		return
	activate(true)


func activate(announce: bool) -> void:
	active = true
	_flag.texture = Pix.flag(Color("f59e0b"), "amber")
	if announce:
		Game.checkpoint_x = pos_m().x
		Sfx.play("checkpoint")
		Game.toast.emit("Checkpoint!", Color("f59e0b"))
		level.fx.burst(pos_m() + Vector2(0, 3), Color("ffcf33"), 20, 6.0)
		_raise = 0.0
		set_process(true)
	else:
		_flag.position.y = -(POLE - 0.1) * Tuning.PX


func _process(delta: float) -> void:
	_raise += delta
	_flag.position.y = -lerpf(0.9, POLE - 0.1, clampf(_raise / 0.6, 0.0, 1.0)) * Tuning.PX
	if _raise > 0.6:
		set_process(false)
