class_name Block
extends StaticBody2D
## Treat blocks ("q": golden paw-print box) and bricks. Position = block centre.
## Hit from below to bump. Bricks shatter for Keeley (or anyone in BEEF MODE),
## for a ground pound, a sonic bark or a shadow dash.

var kind := "q"            ## "q" | "brick" | "used"
var contents := "bone"     ## bone | heart | steak | collar | oneup | "" (empty brick)
var count := 1             ## multi-bone blocks pay out several times
var level: Node

var _spr := Sprite2D.new()
var _bump_t := -1.0
var _shine := 0.0


func setup(def: Dictionary, lvl: Node) -> void:
	level = lvl
	kind = def.get("type", "q")
	contents = def.get("contents", "bone" if kind == "q" else "")
	count = def.get("count", 1)
	position = Tuning.px(Vector2(def["x"], def["y"]))


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("blocks")
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2.ONE * Tuning.PX
	cs.shape = box
	add_child(cs)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.scale = Vector2.ONE * Pix.SCALE
	add_child(_spr)
	_refresh()
	_shine = randf() * TAU


func pos_m() -> Vector2:
	return Tuning.m(global_position)


func _refresh() -> void:
	_spr.texture = Pix.block(kind)


func _process(delta: float) -> void:
	_shine += delta
	if kind == "q":
		var p := 0.5 + 0.5 * sin(_shine * 3.0)
		_spr.modulate = Color(1.0 + p * 0.15, 1.0 + p * 0.12, 1.0)
	if _bump_t >= 0.0:
		_bump_t += delta
		var t := _bump_t / Tuning.BLOCK_BUMP_TIME
		_spr.position.y = -sin(clampf(t, 0.0, 1.0) * PI) * Tuning.BLOCK_BUMP_HEIGHT * Tuning.PX
		if t >= 1.0:
			_spr.position.y = 0.0
			_bump_t = -1.0


func bump(player: Node) -> void:
	if _bump_t >= 0.0:
		return
	level.bump_above(self)
	match kind:
		"used":
			Sfx.play("bump")
		"q":
			_bump_t = 0.0
			_release()
		"brick":
			var strong: bool = player != null and (player.spec["breaks_bricks"] or Game.beef_time > 0.0)
			if strong and contents == "":
				smash(player)
			else:
				_bump_t = 0.0
				Sfx.play("bump")
				if contents != "":
					_release()


## Destructive hit: pound, dash, bark. Bricks shatter; treat blocks just pay out.
func smash(player: Node = null) -> void:
	match kind:
		"brick":
			if contents != "":
				bump(player)
				return
			level.fx.burst(pos_m(), Color("c0602f"), 18, 8.0)
			level.fx.burst(pos_m(), Color("5a2d1a"), 10, 6.0)
			Sfx.play("brick", randf_range(0.9, 1.1))
			Game.add_score(Tuning.SCORE_BRICK)
			level.bump_above(self)
			queue_free()
		"q":
			bump(player)


func _release() -> void:
	if contents == "":
		return
	level.spawn_from_block(contents, pos_m() + Vector2(0, 0.5))
	count -= 1
	if count <= 0:
		kind = "used"
		contents = ""
		_spr.modulate = Color.WHITE
		_refresh()
