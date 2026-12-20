class_name Pickup
extends Area2D
## Collectibles: bone, heart (bacon), steak (BEEF MODE), collar (cape = one-hit
## shield), oneup (ice-cream treat), tag (one of three hidden J3B dog tags per level).
## Spin/bob is driven by Level in a single loop; this node only animates while
## rising out of a treat block. Positions in meters (y up) via pos_m().

const LOOKS := {
	"heart": ["item_bacon", 0.8],
	"steak": ["item_steak", 0.85],
	"collar": ["item_cape", 0.9],
	"oneup": ["item_icetreat", 0.95],
}

var kind := "bone"
var tag_index := -1
var level: Node
var collected := false
var vis := Node2D.new()
var base_y := 0.0          ## meters
var spins := false
var _rise := -1.0
var _rise_from := 0.0


func setup(k: String, pos: Vector2, lvl: Node) -> void:
	kind = k
	level = lvl
	position = Tuning.px(pos)
	base_y = pos.y


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	z_index = 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = (0.55 if kind != "tag" else 0.7) * Tuning.PX
	cs.shape = c
	add_child(cs)
	add_child(vis)
	var s := Sprite2D.new()
	vis.add_child(s)
	match kind:
		"bone":
			s.texture = Pix.bone()
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.scale = Vector2.ONE * Pix.SCALE * 0.85
			spins = true
		"tag":
			s.texture = Pix.tag()
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.scale = Vector2.ONE * Pix.SCALE
			spins = true
			var glow := Sprite2D.new()
			glow.texture = Pix.soft()
			glow.modulate = Color(1.0, 0.85, 0.3, 0.55)
			glow.scale = Vector2.ONE * 1.6
			glow.z_index = -1
			vis.add_child(glow)
		_:
			var l: Array = LOOKS[kind]
			var tex := Art.sprite(l[0])
			s.texture = tex
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var k: float = l[1] * Tuning.PX / maxf(tex.get_width(), tex.get_height())
			s.scale = Vector2(k, k)
	body_entered.connect(_on_body_entered)


func pos_m() -> Vector2:
	return Tuning.m(global_position)


## Pop out of a treat block: rise one unit, then become collectable.
func rise_from_block() -> void:
	monitoring = false
	_rise = 0.0
	_rise_from = Tuning.m(position).y
	base_y = _rise_from + 0.9


func _physics_process(delta: float) -> void:
	if _rise < 0.0:
		set_physics_process(false)
		return
	_rise += delta
	var t := clampf(_rise / 0.45, 0.0, 1.0)
	position.y = -lerpf(_rise_from, base_y, t) * Tuning.PX
	if t >= 1.0:
		_rise = -1.0
		monitoring = true


func _on_body_entered(body: Node2D) -> void:
	if collected or not (body is Player):
		return
	if (body as Player).state == Player.State.DEAD:
		return
	collected = true
	level.collect(self)
	queue_free()
