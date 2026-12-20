class_name Player
extends CharacterBody2D
## The controlled dog. Owns movement + ability state machine; the Level owns
## cross-actor rules (stomps, pickups, bark area effects) and is called back here.
## Logic runs in meters with y up (`v`), converted to pixels for move_and_slide.
##
## States: NORMAL -> DASH (Sniper) / POUND (Keeley) -> NORMAL; any -> DEAD; GOAL at the pole.

enum State { NORMAL, DASH, POUND, DEAD, GOAL, FROZEN }

signal swapped(lead_id: String)

var level: Node          ## Level (untyped to avoid a cyclic class reference)
var spec: Dictionary
var lead_id := "sniper"
var state := State.NORMAL
var facing := 1.0
var rig: DogSprite
var v := Vector2.ZERO    ## velocity, m/s, y up

var autopilot := false          ## demo/test mode drives input
var auto_x := 1.0
var auto_jump := false

var _coyote := 0.0
var _jump_buffer := 0.0
var _jump_held := false
var _cut_done := true
var _air_jumps := 0
var _air_dash_used := false
var _ability_cd := 0.0
var _swap_cd := 0.0
var _invuln := 0.0
var _stun := 0.0
var _state_t := 0.0
var _was_on_floor := true
var _dead_handled := false
var stomp_chain := 0
var _goal_stop_x := INF

## breadcrumb trail for the companion dog (ring buffer, no allocation per frame)
const TRAIL := 40
var trail_pos := PackedVector2Array()
var trail_face := PackedFloat32Array()
var trail_floor := PackedByteArray()
var trail_head := 0

var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.25 * Tuning.PX
	floor_max_angle = deg_to_rad(50)
	z_index = 10
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Tuning.PLAYER_HALF * 2.0 * Tuning.PX
	_shape.shape = box
	_shape.position.y = -Tuning.PLAYER_HALF.y * Tuning.PX
	add_child(_shape)
	rig = DogSprite.new()
	add_child(rig)
	set_lead(Game.lead_dog, false)
	trail_pos.resize(TRAIL)
	trail_face.resize(TRAIL)
	trail_floor.resize(TRAIL)
	for i in TRAIL:
		trail_pos[i] = global_position
		trail_face[i] = 1.0
		trail_floor[i] = 1


func set_lead(id: String, fx := true) -> void:
	lead_id = id
	spec = Dogs.get_spec(id)
	rig.apply_spec(spec)
	Game.lead_dog = id
	if fx and level:
		level.fx.burst(center(), spec["aura"], 18, 4.0, -2.0)
	swapped.emit(id)


func pos_m() -> Vector2:
	return Tuning.m(global_position)


func center() -> Vector2:
	return pos_m() + Vector2(0, Tuning.PLAYER_HALF.y)


func is_dashing() -> bool:
	return state == State.DASH


func is_pounding() -> bool:
	return state == State.POUND


func is_invulnerable() -> bool:
	return _invuln > 0.0 or state == State.DASH or Game.beef_time > 0.0 or state == State.DEAD or state == State.GOAL


# ------------------------------------------------------------------- input
func _in_x() -> float:
	if autopilot:
		return auto_x
	if _stun > 0.0 or state == State.FROZEN:
		return 0.0
	return Input.get_axis("move_left", "move_right")


func _pressed(action: String) -> bool:
	if state == State.FROZEN:
		return false
	if autopilot:
		if action == "jump":
			var j := auto_jump
			auto_jump = false
			return j
		return false
	return Input.is_action_just_pressed(action)


func _held(action: String) -> bool:
	if autopilot:
		return action == "jump"
	return Input.is_action_pressed(action)


# ------------------------------------------------------------------ physics
func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	match state:
		State.NORMAL, State.FROZEN:
			_state_normal(delta)
		State.DASH:
			_state_dash(delta)
		State.POUND:
			_state_pound(delta)
		State.DEAD:
			_state_dead(delta)
			return
		State.GOAL:
			_state_goal(delta)
	_post_move()
	_record_trail()


func _tick_timers(delta: float) -> void:
	_coyote -= delta
	_jump_buffer -= delta
	_ability_cd = maxf(0.0, _ability_cd - delta)
	_swap_cd -= delta
	_invuln -= delta
	_stun -= delta
	_state_t += delta
	if Game.beef_time > 0.0:
		Game.beef_time = maxf(0.0, Game.beef_time - delta)
	var cd_total: float = Tuning.DASH_COOLDOWN if spec["ability"] == "dash" else Tuning.BARK_COOLDOWN
	Game.ability_ready = 1.0 - _ability_cd / cd_total


func _state_normal(delta: float) -> void:
	var on_floor := is_on_floor()
	var ix := _in_x()
	var top_speed: float = spec["run"] * (Tuning.BEEF_SPEED_MUL if Game.beef_time > 0.0 else 1.0)
	var target := ix * top_speed
	var accel := Tuning.ACCEL_GROUND if on_floor else Tuning.ACCEL_AIR
	if absf(ix) < 0.05 and on_floor:
		accel = Tuning.DECEL_GROUND
	elif signf(target) != signf(v.x) and absf(v.x) > 0.5:
		accel *= Tuning.TURN_BOOST
	v.x = move_toward(v.x, target, accel * delta)
	if absf(ix) > 0.05 and _stun <= 0.0:
		facing = signf(ix)

	if on_floor:
		_coyote = Tuning.COYOTE
		_air_jumps = spec["air_jumps"]
		_air_dash_used = false

	if _pressed("jump"):
		_jump_buffer = Tuning.JUMP_BUFFER
	_jump_held = _held("jump")

	if _jump_buffer > 0.0 and _coyote > 0.0:
		_do_jump(spec["jump"], "jump")
	elif _pressed_last_buffer() and _air_jumps > 0 and not on_floor and _coyote <= 0.0:
		_air_jumps -= 1
		_do_jump(spec["jump"] * 0.9, "double")
		level.fx.burst(pos_m(), spec["aura"], 12, 3.0, -1.0)

	# variable jump height: releasing early cuts the ascent
	if not _jump_held and v.y > 0.0 and not _cut_done:
		v.y *= Tuning.JUMP_CUT
		_cut_done = true

	var g := Tuning.GRAVITY_UP if (v.y > 0.0 and _jump_held) else Tuning.GRAVITY_DOWN
	v.y = maxf(v.y - g * delta, -Tuning.MAX_FALL)

	if state == State.FROZEN:
		return
	# abilities
	if _pressed("swap") and _swap_cd <= 0.0:
		_swap()
	if _pressed("ability") and _ability_cd <= 0.0:
		_use_ability(on_floor)
	if not on_floor and spec["can_pound"] and _pressed("move_down") and v.y < 6.0:
		_enter(State.POUND)
		v = Vector2(0, 3.0)
		rig.pose = "pound"


func _pressed_last_buffer() -> bool:
	# a fresh press this frame that couldn't be spent on a ground jump
	return _jump_buffer >= Tuning.JUMP_BUFFER - 0.0001


func _do_jump(jv: float, snd: String) -> void:
	v.y = jv
	_jump_buffer = 0.0
	_coyote = 0.0
	_cut_done = false
	rig.kick_squash(-0.22)
	Sfx.play(snd, randf_range(0.95, 1.05))
	if snd == "jump":
		level.fx.dust(pos_m())


func bounce(bv: float) -> void:
	## External launch (stomp, spring). Respects jump-hold for extra height.
	v.y = bv
	_cut_done = not _held("jump")
	_coyote = 0.0
	_air_jumps = spec["air_jumps"]
	_air_dash_used = false
	rig.kick_squash(-0.25)
	if state == State.POUND:
		_enter(State.NORMAL)


func _use_ability(on_floor: bool) -> void:
	if spec["ability"] == "dash":
		if not on_floor and _air_dash_used:
			return
		_air_dash_used = not on_floor
		_ability_cd = Tuning.DASH_COOLDOWN
		_enter(State.DASH)
		v = Vector2(facing * Tuning.DASH_SPEED, 0)
		rig.pose = "dash"
		rig.set_aura_boost(true)
		Sfx.play("dash")
	else:
		_ability_cd = Tuning.BARK_COOLDOWN
		rig.bark()
		Sfx.play("bark", randf_range(0.95, 1.05))
		level.bark(center() + Vector2(facing * 0.6, 0.2), Tuning.BARK_RADIUS)


func _swap() -> void:
	_swap_cd = Tuning.SWAP_COOLDOWN
	Sfx.play("swap")
	if state == State.DASH or state == State.POUND:
		_enter(State.NORMAL)
	set_lead(Dogs.other(lead_id))
	_air_jumps = mini(_air_jumps, spec["air_jumps"])
	rig.kick_squash(0.3)


func _state_dash(_delta: float) -> void:
	v = Vector2(facing * Tuning.DASH_SPEED, 0)
	if _state_t >= Tuning.DASH_TIME:
		v.x = facing * spec["run"]
		_enter(State.NORMAL)


func _state_pound(delta: float) -> void:
	if _state_t < Tuning.POUND_HANG:
		v = Vector2(0, maxf(v.y - 30.0 * delta, 0.0))
	else:
		v = Vector2(0, -Tuning.POUND_SPEED)


func _state_dead(delta: float) -> void:
	v.y -= Tuning.GRAVITY_DOWN * 0.6 * delta
	global_position += Tuning.px(v) * delta
	rig.spin += delta * 8.0 * facing
	rig.animate(delta, Vector2.ZERO, false)
	if _state_t > Tuning.DEATH_DELAY and not _dead_handled:
		_dead_handled = true
		level.player_dead()


func _state_goal(delta: float) -> void:
	v.y = maxf(v.y - Tuning.GRAVITY_DOWN * delta, -Tuning.MAX_FALL)
	var walk := _state_t > 0.8 and pos_m().x < _goal_stop_x
	v.x = move_toward(v.x, 4.0 if walk else 0.0, 30.0 * delta)
	if not walk and _state_t > 0.8:
		rig.pose = "sit"
	facing = 1.0


func _enter(s: State) -> void:
	if state == State.DASH:
		rig.set_aura_boost(false)
	state = s
	_state_t = 0.0
	if s == State.NORMAL:
		rig.pose = "normal"


func _post_move() -> void:
	var pre_v := v
	velocity = Tuning.px(v)
	move_and_slide()
	v = Tuning.m(velocity)
	var on_floor := is_on_floor()

	var bumped := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		var col := c.get_collider()
		if col == null:
			continue
		if n.y > 0.6 and not bumped and pre_v.y > 0.0 and col.has_method("bump"):
			bumped = true
			col.bump(self)
		elif n.y < -0.6:
			if state == State.POUND and col.has_method("smash"):
				col.smash(self)
			if col.has_method("stood_on"):
				col.stood_on(self)
		elif absf(n.x) > 0.6 and state == State.DASH and col.has_method("smash"):
			col.smash(self)

	if on_floor and not _was_on_floor:
		_on_land(pre_v.y)
	_was_on_floor = on_floor

	rig.facing = facing
	rig.animate(get_physics_process_delta_time(), v, on_floor)
	rig.visible = not (_invuln > 0.0 and fmod(_invuln, 0.16) < 0.07)


func _on_land(impact_vy: float) -> void:
	stomp_chain = 0
	rig.kick_squash(clampf(-impact_vy * 0.012, 0.08, 0.35))
	if impact_vy < -12.0:
		level.fx.dust(pos_m())
	if state == State.POUND:
		_enter(State.NORMAL)
		Sfx.play("pound")
		level.pound_impact(pos_m())
		v.y = 4.0


func _record_trail() -> void:
	trail_head = (trail_head + 1) % TRAIL
	trail_pos[trail_head] = global_position
	trail_face[trail_head] = facing
	trail_floor[trail_head] = 1 if is_on_floor() else 0


func trail_sample(frames_back: int) -> int:
	return (trail_head - frames_back + TRAIL) % TRAIL


# ---------------------------------------------------------------- damage
## Returns true if the hit landed.
func hurt(from_x: float) -> bool:
	if is_invulnerable():
		return false
	if Game.shield:
		Game.shield = false
		Game.changed.emit()
		_invuln = 1.0
		Sfx.play("bump", 1.6)
		level.fx.burst(center(), Color("4aa3ff"), 16, 5.0)
		level.fx.popup(center() + Vector2.UP, "SHIELD!", Color("8fd0ff"))
		return true
	Game.hearts -= 1
	Game.changed.emit()
	if Game.hearts <= 0:
		die()
		return true
	Sfx.play("hurt")
	_invuln = Tuning.INVULN
	_stun = Tuning.HURT_STUN
	var dir := signf(pos_m().x - from_x)
	if dir == 0.0:
		dir = -facing
	v = Vector2(dir * Tuning.KNOCKBACK.x, Tuning.KNOCKBACK.y)
	if state != State.NORMAL:
		_enter(State.NORMAL)
	level.shake(0.35)
	return true


func die() -> void:
	if state == State.DEAD:
		return
	Game.hearts = 0
	Game.changed.emit()
	_enter(State.DEAD)
	rig.pose = "dead"
	rig.visible = true
	_shape.set_deferred("disabled", true)
	v = Vector2(0, Tuning.DEATH_HOP)
	z_index = 60
	Sfx.play("die")
	Sfx.stop_music()
	level.shake(0.5)


func reach_goal(stop_x := INF) -> void:
	_goal_stop_x = stop_x
	_enter(State.GOAL)
	v.x = 0.0
	_invuln = 0.0


func freeze(on: bool) -> void:
	if on:
		_enter(State.FROZEN)
		v.x = 0.0
	elif state == State.FROZEN:
		_enter(State.NORMAL)
