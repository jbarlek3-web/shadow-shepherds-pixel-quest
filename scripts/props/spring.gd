class_name Spring
extends StaticBody2D
## Bounce pad. Landing on it launches the player; hold jump to go higher.
## Solid on top, so it reports landings through the same `stood_on` hook as crumbling planks.

const TOP := 0.6

var _pad := Sprite2D.new()
var _squish := 0.0


func setup(def: Dictionary) -> void:
	position = Tuning.px(Vector2(def["x"], def["y"]))


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 3
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(1.2, TOP) * Tuning.PX
	cs.shape = box
	cs.position.y = -TOP * 0.5 * Tuning.PX
	add_child(cs)
	_pad.texture = Pix.spring()
	_pad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pad.centered = true
	_pad.offset = Vector2(0, -6)
	_pad.scale = Vector2.ONE * Pix.SCALE * 0.9
	add_child(_pad)
	set_process(false)


func stood_on(p: Node = null) -> void:
	var pl := p as Player
	if pl == null or pl.state == Player.State.DEAD:
		return
	var held := Input.is_action_pressed("jump") or pl.autopilot
	pl.bounce(Tuning.SPRING_VEL_HELD if held else Tuning.SPRING_VEL)
	Sfx.play("spring")
	_squish = 0.25
	set_process(true)


func _process(delta: float) -> void:
	_squish = maxf(0.0, _squish - delta)
	var s := sin(_squish / 0.25 * PI)
	_pad.scale = Vector2(Pix.SCALE * 0.9 * (1.0 + s * 0.25), Pix.SCALE * 0.9 * (1.0 - s * 0.45))
	if _squish <= 0.0:
		set_process(false)
