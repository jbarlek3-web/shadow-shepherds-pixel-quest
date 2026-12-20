class_name Enemy
extends CharacterBody2D
## Neighbourhood baddies. Behaviour comes from the level data `kind`; the sprite
## is picked per stage theme so each stage has its own cast.
##  roomba    — ground patroller with a patrol/alert/chase/recover state machine
##  dustbunny — hops toward the player
##  drone     — flies a figure-eight, ignores terrain
##  burr      — spiky/heavy roller; cannot be stomped (bark, dash or BEEF it)
## Contact rules (stomp vs hurt) are resolved centrally by Level.
## Logic in meters (y up), like the Player.

enum Ai { PATROL, ALERT, CHASE, RECOVER }

## theme -> kind -> sprite options (alternated per enemy)
const CAST := {
	"meadow": {"roomba": ["squirrel", "gnome"], "dustbunny": ["dustBunny"], "drone": ["crow"], "burr": ["lawnmower"]},
	"rooftops": {"roomba": ["cat", "mouse"], "dustbunny": ["slime"], "drone": ["bat"], "burr": ["tire"]},
	"park": {"roomba": ["skater", "squirrel"], "dustbunny": ["dustBunny"], "drone": ["crow"], "burr": ["lawnmower"]},
	"depot": {"roomba": ["roboVac", "wildwolf"], "dustbunny": ["slime"], "drone": ["bat"], "burr": ["sawblade"]},
	"kitchen": {"roomba": ["roboVac", "slipper", "mouse"], "dustbunny": ["slime", "dustBunny"], "drone": ["crow"], "burr": ["sawblade"]},
	"laundry": {"roomba": ["slipper", "roboVac"], "dustbunny": ["dustBunny"], "drone": ["wraith"], "burr": ["sawblade"]},
	"sewer": {"roomba": ["mouse"], "dustbunny": ["slime"], "drone": ["bat"], "burr": ["tire"]},
	"snow": {"roomba": ["wildwolf"], "dustbunny": ["dustBunny"], "drone": ["bat"], "burr": ["snowball"]},
	"forest": {"roomba": ["wildwolf", "squirrel"], "dustbunny": ["slime"], "drone": ["wraith", "bat"], "burr": ["boar"]},
	"lair": {"roomba": ["wildwolf"], "dustbunny": ["slime"], "drone": ["imp", "wraith"], "burr": ["sawblade"]},
}
## sprite -> [height m, half x, half y, art faces (+1 right / -1 left), spins]
const LOOK := {
	"squirrel": [1.15, 0.5, 0.45, -1, false],
	"gnome": [1.3, 0.4, 0.55, 1, false],
	"dustBunny": [1.0, 0.45, 0.42, 1, false],
	"crow": [1.1, 0.55, 0.4, -1, false],
	"lawnmower": [0.95, 0.7, 0.4, 1, false],
	"cat": [1.0, 0.6, 0.42, -1, false],
	"mouse": [0.55, 0.5, 0.25, -1, false],
	"slime": [0.85, 0.5, 0.38, 1, false],
	"bat": [0.75, 0.6, 0.3, 1, false],
	"tire": [1.0, 0.45, 0.45, 1, true],
	"skater": [1.5, 0.45, 0.6, 1, false],
	"roboVac": [0.55, 0.65, 0.28, 1, false],
	"wildwolf": [1.1, 0.7, 0.45, -1, false],
	"sawblade": [1.0, 0.45, 0.45, 1, true],
	"slipper": [0.7, 0.65, 0.33, -1, false],
	"boar": [1.1, 0.7, 0.45, -1, false],
	"imp": [1.25, 0.5, 0.5, 1, false],
	"wraith": [1.35, 0.45, 0.55, 1, false],
	"snowball": [1.0, 0.45, 0.45, 1, true],
}

static var _alt := 0

var kind := "roomba"
var look := "squirrel"
var speed := 2.5
var range_x := 4.0
var passive := false
var alive := true
var stompable := true
var half := Vector2(0.55, 0.35)
var dir := -1.0
var level: Node
var v := Vector2.ZERO

var _origin := Vector2.ZERO
var _t := 0.0
var _ai := Ai.PATROL
var _ai_t := 0.0
var _hop_t := 0.0
var _vis := Node2D.new()
var _spr := Sprite2D.new()
var _art_face := 1.0
var _spins := false
var _alert: Label
var _ledge: RayCast2D
var _death_t := -1.0
var _death_mode := ""
var _squash := Vector2.ONE


func setup(def: Dictionary, lvl: Node, theme: String) -> void:
	level = lvl
	kind = def["kind"]
	speed = def.get("speed", 2.5)
	range_x = def.get("range", 4.0)
	passive = def.get("passive", false)
	_origin = Vector2(def["x"], def["y"])
	position = Tuning.px(_origin)
	_t = randf() * 10.0
	_hop_t = randf() * Tuning.BUNNY_HOP_EVERY
	var options: Array = CAST.get(theme, CAST["meadow"])[kind]
	look = def.get("sprite", options[_alt % options.size()])
	_alt += 1


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.2 * Tuning.PX
	z_index = 5
	var l: Array = LOOK[look]
	half = Vector2(l[1], l[2])
	_art_face = l[3]
	_spins = l[4]
	stompable = kind != "burr"
	if kind == "drone":
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		collision_mask = 0
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = half * 2.0 * Tuning.PX
	cs.shape = box
	cs.position.y = -half.y * Tuning.PX
	add_child(cs)
	_ledge = RayCast2D.new()
	_ledge.position = Vector2((half.x + 0.2) * Tuning.PX, -0.3 * Tuning.PX)
	_ledge.target_position = Vector2(0, 0.8 * Tuning.PX)
	_ledge.collision_mask = 1
	add_child(_ledge)
	add_child(_vis)
	_vis.add_child(_spr)
	var h: float = l[0] * Tuning.PX
	Art.fit(_spr, Art.sprite("enemy_" + look), h)
	if _spins:
		# spin around the middle instead of the feet
		_spr.position.y = -h * 0.5
		_spr.offset = Vector2.ZERO
	_alert = Label.new()
	_alert.text = "!"
	_alert.add_theme_font_size_override("font_size", 40)
	_alert.add_theme_constant_override("outline_size", 12)
	_alert.add_theme_color_override("font_color", Color("ffcf33"))
	_alert.add_theme_color_override("font_outline_color", Color("2a1f1a"))
	_alert.position = Vector2(-8, -h - 52)
	_alert.visible = false
	add_child(_alert)


func pos_m() -> Vector2:
	return Tuning.m(global_position)


func center() -> Vector2:
	return pos_m() + Vector2(0, half.y)


func _physics_process(delta: float) -> void:
	if _death_t >= 0.0:
		_animate_death(delta)
		return
	_t += delta
	match kind:
		"roomba":
			_roomba(delta)
		"dustbunny":
			_bunny(delta)
		"drone":
			_drone(delta)
		"burr":
			_walker(delta, speed)
	_present(delta)


func _move() -> void:
	velocity = Tuning.px(v)
	move_and_slide()
	v = Tuning.m(velocity)


func _gravity(delta: float) -> void:
	if not is_on_floor():
		v.y = maxf(v.y - Tuning.ENEMY_GRAVITY * delta, -Tuning.MAX_FALL)


## Shared ground walker: turns at walls, ledges and the edge of its patrol range.
func _walker(delta: float, spd: float, respect_range := true) -> void:
	_gravity(delta)
	_ledge.position.x = (half.x + 0.2) * dir * Tuning.PX
	_ledge.force_raycast_update()
	var p := pos_m()
	if is_on_floor() and (is_on_wall() or not _ledge.is_colliding()):
		dir = -dir
	elif respect_range:
		if p.x < _origin.x - range_x and dir < 0.0:
			dir = 1.0
		elif p.x > _origin.x + range_x and dir > 0.0:
			dir = -1.0
	v.x = dir * spd
	_move()


func _roomba(delta: float) -> void:
	var pl: Player = level.player
	var me := pos_m()
	var pp := pl.pos_m()
	var dx := pp.x - me.x
	var dy := absf(pp.y - me.y)
	var sees := not passive and pl.state != Player.State.DEAD and dy < Tuning.ROOMBA_VERTICAL
	match _ai:
		Ai.PATROL:
			_walker(delta, speed)
			if sees and absf(dx) < Tuning.ROOMBA_DETECT and signf(dx) == dir:
				_ai = Ai.ALERT
				_ai_t = 0.0
				_alert.visible = true
				Sfx.play("alert", 1.0, -6.0)
		Ai.ALERT:
			_ai_t += delta
			v.x = 0.0
			_gravity(delta)
			_move()
			_alert.position.y = -LOOK[look][0] * Tuning.PX - 52 - absf(sin(_ai_t * 18.0)) * 8.0
			if _ai_t > Tuning.ROOMBA_ALERT:
				_ai = Ai.CHASE
				_alert.visible = false
		Ai.CHASE:
			if dx != 0.0:
				dir = signf(dx)
			_walker(delta, speed * Tuning.ROOMBA_CHASE_MUL, false)
			var leashed := absf(me.x - _origin.x) > range_x + 6.0
			if not sees or absf(dx) > Tuning.ROOMBA_GIVE_UP or leashed:
				_ai = Ai.RECOVER
				_ai_t = 0.0
		Ai.RECOVER:
			_ai_t += delta
			dir = signf(_origin.x - me.x) if absf(_origin.x - me.x) > 0.3 else dir
			_walker(delta, speed, false)
			if absf(_origin.x - me.x) < 0.5 or _ai_t > 4.0:
				_ai = Ai.PATROL


func _bunny(delta: float) -> void:
	_gravity(delta)
	if is_on_floor():
		v.x = move_toward(v.x, 0.0, 20.0 * delta)
		_hop_t += delta
		if _hop_t > Tuning.BUNNY_HOP_EVERY:
			_hop_t = 0.0
			var pl: Player = level.player
			var dx := pl.pos_m().x - pos_m().x
			if absf(dx) < 9.0 and not passive:
				dir = signf(dx)
			elif absf(pos_m().x - _origin.x) > range_x:
				dir = signf(_origin.x - pos_m().x)
			v.y = Tuning.BUNNY_HOP_VEL
			v.x = dir * speed * 1.4
			_squash = Vector2(0.75, 1.3)
	if is_on_wall():
		dir = -dir
		v.x = dir * absf(v.x)
	_move()


func _drone(delta: float) -> void:
	var w := speed / maxf(range_x, 0.5)
	var target := _origin + Vector2(sin(_t * w) * range_x, sin(_t * w * 2.0) * 0.7)
	v = (target - pos_m()) / maxf(delta, 0.0001)
	global_position = Tuning.px(target)
	dir = signf(cos(_t * w))


func _present(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-8.0 * delta))
	var s := _squash
	match kind:
		"drone":
			s.y *= 1.0 + sin(_t * 18.0) * 0.12      # wing flap
		"roomba":
			if is_on_floor() and absf(v.x) > 0.3:
				_vis.rotation = sin(_t * 14.0) * 0.06
				s.y *= 1.0 + absf(sin(_t * 14.0)) * 0.05
	_vis.scale = s
	if _spins:
		_spr.rotation += v.x * delta / 0.5
	else:
		_spr.flip_h = (dir * _art_face) < 0.0


# ---------------------------------------------------------------- death
## mode: "stomp" (flatten) or "knock" (spin off screen)
func defeat(mode: String, from_x := 0.0) -> void:
	if not alive:
		return
	alive = false
	_alert.visible = false
	set_collision_layer_value(3, false)
	collision_mask = 0
	_death_mode = mode
	_death_t = 0.0
	z_index = 40
	if mode == "knock":
		var d := signf(pos_m().x - from_x)
		v = Vector2((d if d != 0.0 else 1.0) * 5.0, 11.0)
	else:
		_vis.scale = Vector2(1.35, 0.25)


func _animate_death(delta: float) -> void:
	_death_t += delta
	if _death_mode == "knock":
		v.y -= Tuning.ENEMY_GRAVITY * delta
		global_position += Tuning.px(v) * delta
		_vis.rotation += delta * 12.0
		_vis.scale.y = -absf(_vis.scale.y)
		if _death_t > 2.0:
			queue_free()
	else:
		_vis.modulate.a = 1.0 - clampf((_death_t - 0.25) / 0.25, 0.0, 1.0)
		if _death_t > 0.5:
			queue_free()
