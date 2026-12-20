class_name Boss
extends CharacterBody2D
## A boss. Look and numbers come from Bosses.SPECS (mailman, vacuum, ratking, yeti, wolf, shadow).
## PATROL (walks, lobs letters) -> WINDUP (telegraph) -> CHARGE (rushes until a wall)
## -> STUNNED (dizzy: stomp him now!) -> back to PATROL. A sonic bark also stuns him.
## At 1 HP it is ENRAGED: faster, shorter windup, triple volleys.
## Logic in meters (y up).

enum S { INTRO, PATROL, WINDUP, CHARGE, STUNNED, HURT, DEAD }

var spec: Dictionary

var level: Node
var hp := 3
var state := S.INTRO
var half := Vector2(1.0, 1.6)
var dir := -1.0
var arena_min := 0.0
var arena_max := 0.0
var v := Vector2.ZERO

var _t := 0.0
var _throw_t := 0.0
var _vis := Node2D.new()
var _spr := Sprite2D.new()
var _stars := Node2D.new()
var _excl: Label
var _walk_phase := 0.0
var _enraged := false
var _iframes := 0.0
var _stun_len := 0.0
var _throw_kick := 0.0


func setup(id: String, x: float, y: float, a_min: float, a_max: float, lvl: Node) -> void:
	level = lvl
	spec = Bosses.get_spec(id)
	hp = spec["hp"]
	half = spec["half"]
	position = Tuning.px(Vector2(x, y))
	arena_min = a_min
	arena_max = a_max


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	z_index = 6
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = half * 2.0 * Tuning.PX
	cs.shape = box
	cs.position.y = -half.y * Tuning.PX
	add_child(cs)
	add_child(_vis)
	_vis.add_child(_spr)
	Art.fit(_spr, Art.sprite(spec["sprite"]), spec["height"] * Tuning.PX)
	_stars.position.y = -(float(spec["height"]) + 0.3) * Tuning.PX
	_stars.visible = false
	_stars.draw.connect(_draw_stars)
	add_child(_stars)
	_excl = Label.new()
	_excl.text = "!!"
	_excl.add_theme_font_size_override("font_size", 64)
	_excl.add_theme_constant_override("outline_size", 16)
	_excl.add_theme_color_override("font_color", Color("ff4f4f"))
	_excl.add_theme_color_override("font_outline_color", Color("2a1f1a"))
	_excl.position = Vector2(-28, -(float(spec["height"]) + 1.6) * Tuning.PX)
	_excl.visible = false
	add_child(_excl)
	Game.boss_hp = -1     # the HUD bar appears when the arena closes (Level._arena_check)
	Game.changed.emit()


func _draw_stars() -> void:
	for i in 4:
		var a := _t * 5.0 + i * TAU / 4.0
		var p := Vector2(cos(a) * 46.0, sin(a) * 12.0)
		var col := Color("ffcf33")
		_stars.draw_rect(Rect2(p - Vector2(6, 2), Vector2(12, 4)), col)
		_stars.draw_rect(Rect2(p - Vector2(2, 6), Vector2(4, 12)), col)


func pos_m() -> Vector2:
	return Tuning.m(global_position)


func center() -> Vector2:
	return pos_m() + Vector2(0, half.y)


func is_stunned() -> bool:
	return state == S.STUNNED and _iframes <= 0.0


func alive() -> bool:
	return state != S.DEAD


func activate() -> void:
	if state == S.INTRO:
		_enter(S.PATROL)


func _enter(s: S) -> void:
	state = s
	_t = 0.0
	_excl.visible = s == S.WINDUP
	_stars.visible = s == S.STUNNED


func _physics_process(delta: float) -> void:
	_t += delta
	_iframes -= delta
	if state == S.DEAD:
		v.y -= Tuning.ENEMY_GRAVITY * delta
		global_position += Tuning.px(v) * delta
		_vis.rotation += delta * 2.0
		if _t > 3.0:
			queue_free()
		return
	if not is_on_floor():
		v.y = maxf(v.y - Tuning.ENEMY_GRAVITY * delta, -Tuning.MAX_FALL)
	var p: Player = level.player
	var me := pos_m()
	var mul := 1.5 if _enraged else 1.0
	var shake_x := 0.0
	match state:
		S.INTRO:
			v.x = 0.0
			dir = -1.0
		S.PATROL:
			if me.x < arena_min + 1.5:
				dir = 1.0
			elif me.x > arena_max - 1.5:
				dir = -1.0
			v.x = dir * float(spec["walk"]) * mul
			_throw_t += delta
			if spec["projectile"] != "" and _throw_t > float(spec["throw_every"]) / mul:
				_throw_t = 0.0
				_throw(p)
			if _t > float(spec["patrol"]) * (0.72 if _enraged else 1.0):
				dir = signf(p.pos_m().x - me.x)
				_enter(S.WINDUP)
		S.WINDUP:
			v.x = 0.0
			shake_x = sin(_t * 60.0) * 4.0
			if _t > Tuning.BOSS_WINDUP / mul:
				_enter(S.CHARGE)
		S.CHARGE:
			v.x = dir * float(spec["charge"]) * mul
			var hit_wall := is_on_wall() or (dir < 0.0 and me.x < arena_min + 1.1) or (dir > 0.0 and me.x > arena_max - 1.1)
			if hit_wall and _t > 0.2:
				Sfx.play("pound", 0.7)
				level.shake(0.6)
				level.fx.burst(center() + Vector2(dir * half.x, 0), Color("e8dcc0"), 16, 6.0)
				v.x = -dir * 3.0
				v.y = 6.0
				stun(Tuning.BOSS_STUN)
		S.STUNNED:
			v.x = move_toward(v.x, 0.0, 20.0 * delta)
			_stars.queue_redraw()
			if _t > _stun_len:
				_enter(S.PATROL)
		S.HURT:
			v.x = move_toward(v.x, 0.0, 20.0 * delta)
			_vis.visible = fmod(_t, 0.12) < 0.07
			if _t > 0.9:
				_vis.visible = true
				_enter(S.PATROL)
	velocity = Tuning.px(v)
	move_and_slide()
	v = Tuning.m(velocity)
	var lo := (arena_min + half.x) * Tuning.PX
	var hi := (arena_max - half.x) * Tuning.PX
	global_position.x = clampf(global_position.x, lo, hi)
	_present(delta, shake_x)


func _present(delta: float, shake_x: float) -> void:
	var moving := absf(v.x) > 0.3
	if moving:
		_walk_phase += delta * absf(v.x) * 1.6
		dir = signf(v.x) if state != S.HURT and state != S.STUNNED else dir
	_spr.flip_h = (dir * float(spec["face"])) < 0.0
	var bob := -absf(sin(_walk_phase * PI)) * 6.0 if moving and is_on_floor() else 0.0
	var lean := 0.0
	match state:
		S.CHARGE:
			lean = dir * 0.18
		S.STUNNED:
			lean = sin(_t * 7.0) * 0.12
		S.WINDUP:
			lean = -dir * 0.1
	_vis.position = Vector2(shake_x, bob)
	_vis.rotation = lerp_angle(_vis.rotation, lean, 1.0 - exp(-10.0 * delta))
	_throw_kick = maxf(0.0, _throw_kick - delta * 4.0)
	var sq := sin(_throw_kick * PI) * 0.08
	_vis.scale = Vector2(1.0 + sq, 1.0 - sq)
	var tint := Color(1, 1, 1)
	if _enraged:
		tint = Color(1.0, 0.62, 0.58)
	if state == S.WINDUP and fmod(_t, 0.16) < 0.08:
		tint = Color(1.0, 0.45, 0.4)
	_spr.modulate = tint


func stun(duration: float) -> void:
	if state == S.DEAD or state == S.HURT:
		return
	_stun_len = duration
	_enter(S.STUNNED)


func bark_hit() -> void:
	if state in [S.PATROL, S.WINDUP, S.CHARGE]:
		stun(Tuning.BOSS_BARK_STUN)
		level.fx.popup(center() + Vector2(0, 2.5), "DAZED!", Color("7fe9ff"))


## Called by Level when the player lands on his head while stunned.
func take_stomp() -> void:
	if not is_stunned():
		return
	hp -= 1
	Game.boss_hp = hp
	Game.changed.emit()
	Sfx.play("boss_hit")
	level.shake(0.7)
	level.fx.burst(center() + Vector2(0, 1.5), Color("fff6e5"), 24, 9.0)
	_iframes = 0.6
	if hp <= 0:
		_enter(S.DEAD)
		v = Vector2(dir * -4.0, 14.0)
		set_collision_layer_value(3, false)
		collision_mask = 0
		_excl.visible = false
		z_index = 60
		level.boss_defeated()
		return
	if hp == 1 and not _enraged:
		_enraged = true
		level.fx.popup(center() + Vector2(0, 2.5), "ENRAGED!", Color("ff4f4f"))
	_enter(S.HURT)


func _throw(p: Player) -> void:
	_throw_kick = 1.0
	Sfx.play("throw")
	var origin := pos_m() + Vector2(dir * half.x * 0.6, float(spec["height"]) * 0.8)
	var dx := p.pos_m().x - origin.x
	var flight := 1.1
	var vx := clampf(dx / flight, -9.0, 9.0)
	var vy := 0.5 * Tuning.LETTER_GRAVITY * flight - 2.0
	level.throw_letter(origin, Vector2(vx, vy))
	if _enraged:
		level.throw_letter(origin, Vector2(vx * 0.6, vy + 3.0))
		level.throw_letter(origin, Vector2(vx * 1.35, vy - 1.0))
