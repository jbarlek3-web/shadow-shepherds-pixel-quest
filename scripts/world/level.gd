class_name Level
extends Node2D
## Builds a level from data (Levels.*) and owns the cross-actor rules:
## stomps/knockouts, pickups, sonic bark + ground-pound area effects, hazards,
## the boss arena, letter projectiles (pooled) and the goal sequence.
## Rules run in meters (y up); nodes are placed in pixels via Tuning.px().
## Talks to Main only through signals.

signal finished(result: Dictionary)
signal died

const THEMES := {
	"meadow": {"bg": "meadow", "music": "meadow", "tint": Color(0.93, 0.95, 0.97)},
	"rooftops": {"bg": "street", "music": "rooftops", "tint": Color(0.9, 0.9, 1.0)},
	"park": {"bg": "park", "music": "park", "tint": Color(0.93, 0.95, 0.97)},
	"depot": {"bg": "junkyard", "music": "depot", "tint": Color(0.9, 0.88, 0.88)},
	"kitchen": {"bg": "kitchen", "music": "kitchen", "tint": Color(0.95, 0.95, 0.95)},
	"laundry": {"bg": "laundry", "music": "laundry", "tint": Color(0.93, 0.95, 0.98)},
	"sewer": {"bg": "sewer", "music": "sewer", "tint": Color(0.9, 0.95, 0.92)},
	"snow": {"bg": "snow", "music": "snow", "tint": Color(0.95, 0.97, 1.0)},
	"forest": {"bg": "forest", "music": "forest", "tint": Color(0.9, 0.92, 1.0)},
	"lair": {"bg": "lair", "music": "lair", "tint": Color(0.95, 0.9, 0.95)},
}

var def: Dictionary
var level_id := ""
var theme := "meadow"
var title_mode := false
var spawn_override := NAN

var player: Player
var companion: Companion
var camera: CameraRig
var backdrop: Backdrop
var fx: Fx
var boss: Boss

var enemies: Array[Enemy] = []
var pickups: Array[Pickup] = []
var hazards: Array[Area2D] = []
var checkpoints: Array[Checkpoint] = []
var _goal: Goal

var _kill_y := -12.0
var _done := false
var _last_sec := -1
var _beef_fx_t := 0.0
var _arena_closed := false
var _arena_walls: Array[StaticBody2D] = []
var _time := 0.0

var _letters: Array[Sprite2D] = []
var _letter_vel := PackedVector2Array()     ## m/s, y up
var _letter_pos := PackedVector2Array()     ## meters
var _letter_on := PackedByteArray()
var _ray_q: PhysicsRayQueryParameters2D


func setup(level_def: Dictionary, spawn_x := NAN, is_title := false) -> void:
	def = level_def
	level_id = def["id"]
	theme = def["theme"]
	spawn_override = spawn_x
	title_mode = is_title
	_kill_y = def["kill_y"]


func _ready() -> void:
	var th: Dictionary = THEMES.get(theme, THEMES["meadow"])
	backdrop = Backdrop.new().setup(th["bg"], th["tint"])
	add_child(backdrop)
	fx = Fx.new()
	_build_ground()
	_build_platforms()
	_build_blocks()
	_build_props()
	_build_pickups()
	if not title_mode:
		_build_enemies()
	_build_letters()
	_spawn_player()
	add_child(fx)
	_ray_q = PhysicsRayQueryParameters2D.create(Vector2.ZERO, Vector2.DOWN, 1)
	if not title_mode:
		Sfx.play_music(th["music"])


# ======================================================================= build
func _build_ground() -> void:
	var tiles := Pix.ground(theme)
	# dark chasm behind the play strip so pits read as drops, not as backdrop
	var x_min: float = float(def["ground"][0][0]) - 40.0
	var x_max: float = float(def["ground"][-1][1]) + 40.0
	var top_px := 0.2 * Tuning.PX
	add_child(PitShade.new().setup(Rect2(x_min * Tuning.PX, top_px, (x_max - x_min) * Tuning.PX, (-_kill_y + 30.0) * Tuning.PX)))
	for seg in def["ground"]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		var top: float = seg[2]
		var bottom := _kill_y - 6.0
		var size_m := Vector2(x1 - x0, top - bottom)
		var sb := StaticBody2D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		sb.position = Tuning.px(Vector2(x0, top))
		var cs := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = size_m * Tuning.PX
		cs.shape = box
		cs.position = box.size * 0.5
		sb.add_child(cs)
		sb.add_child(Tiled.new().setup(size_m * Tuning.PX, tiles[0], tiles[1], true))
		add_child(sb)


func _build_platforms() -> void:
	for p in def["plats"]:
		var kind: String = p.get("kind", "wood")
		var thick: float = p.get("h", 0.6)
		var size_m := Vector2(p["w"], thick)
		var tex := Pix.platform(kind)
		if p.has("move"):
			var mp := MovingPlatform.new()
			mp.setup(p, size_m, tex)
			add_child(mp)
			continue
		var sb := StaticBody2D.new()
		sb.collision_layer = 1
		sb.position = Tuning.px(Vector2(p["x"], float(p["y"]) - thick * 0.5))
		var cs := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = size_m * Tuning.PX
		cs.shape = box
		sb.add_child(cs)
		var vis := Tiled.new().setup(box.size, tex, tex if kind == "chimney" else null, kind != "cloud")
		vis.position = -box.size * 0.5
		sb.add_child(vis)
		if kind == "chimney":
			var cap := Tiled.new().setup(Vector2(box.size.x + 12.0, 14.0), Pix.platform("stone"), null, true)
			cap.position = Vector2(-box.size.x * 0.5 - 6.0, -box.size.y * 0.5 - 6.0)
			sb.add_child(cap)
		add_child(sb)
	for c in def["crumble"]:
		var cp := CrumblePlatform.new()
		cp.setup(c)
		add_child(cp)


func _build_blocks() -> void:
	for b in def["blocks"]:
		var blk := Block.new()
		blk.setup(b, self)
		add_child(blk)


func _build_props() -> void:
	for s in def["springs"]:
		var sp := Spring.new()
		sp.setup(s)
		add_child(sp)
	for c in def["checkpoints"]:
		var cp := Checkpoint.new()
		cp.setup(c.x, c.y, self)
		add_child(cp)
		checkpoints.append(cp)
	for hz in def["hazards"]:
		_build_thorns(hz[0], hz[1], hz[2])
	if not def.has("boss"):
		_goal = Goal.new()
		_goal.setup(def["goal"].x, def["goal"].y, self)
		add_child(_goal)


func _build_thorns(x0: float, x1: float, y: float) -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	a.position = Tuning.px(Vector2(x0, y))
	a.z_index = 3
	var w := (x1 - x0) * Tuning.PX
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(w - 0.2 * Tuning.PX, 0.7 * Tuning.PX)
	cs.shape = box
	cs.position = Vector2(w * 0.5, -0.35 * Tuning.PX)
	a.add_child(cs)
	var vis := Tiled.new().setup(Vector2(w, 30.0), Pix.thorns(), null, false)
	vis.position = Vector2(0, -30.0)
	a.add_child(vis)
	add_child(a)
	hazards.append(a)


func _build_pickups() -> void:
	for it in def["items"]:
		_add_pickup(it[0], Vector2(it[1], it[2]))
	var got: Array = Game.tags_for(level_id)
	var tags: Array = def["tags"]
	for i in tags.size():
		if got[i]:
			continue
		var p := _add_pickup("tag", tags[i])
		p.tag_index = i


func _add_pickup(kind: String, pos: Vector2) -> Pickup:
	var p := Pickup.new()
	p.setup(kind, pos, self)
	add_child(p)
	pickups.append(p)
	return p


func _build_enemies() -> void:
	for e in def["enemies"]:
		var en := Enemy.new()
		en.setup(e, self, theme)
		add_child(en)
		enemies.append(en)
	if def.has("boss"):
		var b: Dictionary = def["boss"]
		boss = Boss.new()
		boss.setup(b.get("id", "mailman"), b["x"], b["y"], b["arena_min"], b["arena_max"], self)
		add_child(boss)


func _build_letters() -> void:
	_letter_vel.resize(Tuning.LETTER_POOL)
	_letter_pos.resize(Tuning.LETTER_POOL)
	_letter_on.resize(Tuning.LETTER_POOL)
	var look := _projectile_look()
	for i in Tuning.LETTER_POOL:
		var s := Sprite2D.new()
		s.texture = look[0]
		s.texture_filter = look[1]
		s.scale = look[2]
		s.modulate = look[3]
		s.z_index = 30
		s.visible = false
		add_child(s)
		_letters.append(s)
		_letter_on[i] = 0


func _spawn_player() -> void:
	var pos: Vector2 = def["spawn"]
	if not is_nan(spawn_override):
		for cp in checkpoints:
			if is_equal_approx(cp.pos_m().x, spawn_override):
				cp.activate(false)
				pos = cp.pos_m() + Vector2(0, 0.2)
	player = Player.new()
	player.level = self
	player.position = Tuning.px(pos)
	add_child(player)
	companion = Companion.new()
	add_child(companion)
	companion.setup(player)
	camera = CameraRig.new()
	camera.backdrop = backdrop
	add_child(camera)
	camera.target = player
	camera.min_x = float(def["ground"][0][0]) + 13.5
	camera.max_x = float(def["goal"].x) + 8.0
	camera.title_mode = title_mode
	camera.snap()
	if title_mode:
		player.freeze(true)
		player.visible = false
		companion.visible = false


# ===================================================================== update
func _process(delta: float) -> void:
	_time += delta
	# one loop spins/bobs every pickup (cheaper than a _process per pickup)
	for p in pickups:
		if p.collected:
			continue
		if p.spins:
			p.vis.scale.x = cos(_time * 3.2 + p.position.x * 0.01)
		if p._rise < 0.0:
			p.position.y = -(p.base_y + sin(_time * 3.0 + p.position.x * 0.02) * 0.1) * Tuning.PX


func _physics_process(delta: float) -> void:
	if title_mode:
		return
	_update_letters(delta)
	if _done:
		return
	if player.state != Player.State.DEAD:
		Game.level_time += delta
		var sec := int(Game.level_time)
		if sec != _last_sec:
			_last_sec = sec
			Game.changed.emit()
		if player.pos_m().y < _kill_y:
			player.die()
		_contacts()
		_hazards()
		_beef_tick(delta)
		_arena_check()
	if player.autopilot:
		_autopilot()


func _contacts() -> void:
	var pc := player.center()
	var ph := Tuning.PLAYER_HALF
	for e in enemies:
		if not is_instance_valid(e) or not e.alive:
			continue
		var ec := e.center()
		if absf(pc.x - ec.x) > ph.x + e.half.x - 0.08 or absf(pc.y - ec.y) > ph.y + e.half.y - 0.04:
			continue
		if player.is_dashing() or Game.beef_time > 0.0 or player.is_pounding():
			knock(e, pc.x)
		elif e.stompable and player.v.y < 1.0 and player.pos_m().y > ec.y:
			_stomp(e)
		else:
			player.hurt(ec.x)
	if boss and is_instance_valid(boss) and boss.alive() and boss.state != Boss.S.HURT and boss.state != Boss.S.INTRO:
		var bc := boss.center()
		if absf(pc.x - bc.x) < ph.x + boss.half.x - 0.1 and absf(pc.y - bc.y) < ph.y + boss.half.y - 0.05:
			var from_above := player.v.y < 1.0 and player.pos_m().y > bc.y + boss.half.y * 0.4
			if from_above:
				if boss.is_stunned():
					boss.take_stomp()
					player.bounce(Tuning.STOMP_BOUNCE_HELD)
				else:
					player.bounce(Tuning.STOMP_BOUNCE)
					Sfx.play("bump", 0.8)
			elif not boss.is_stunned():
				player.hurt(bc.x)


func _stomp(e: Enemy) -> void:
	e.defeat("stomp")
	var chain := player.stomp_chain
	player.stomp_chain += 1
	var held := Input.is_action_pressed("jump") or player.autopilot
	player.bounce(Tuning.STOMP_BOUNCE_HELD if held else Tuning.STOMP_BOUNCE)
	Sfx.play("stomp", 1.0 + minf(chain, 8) * 0.08)
	fx.burst(e.center(), Color("e8dcc0"), 10, 4.0)
	if chain >= Tuning.STOMP_CHAIN_SCORES.size():
		Game.add_life()
		fx.popup(e.center() + Vector2.UP, "1UP", Color("5fd35f"))
	else:
		var pts: int = Tuning.STOMP_CHAIN_SCORES[chain]
		Game.add_score(pts)
		fx.popup(e.center() + Vector2(0, 1), str(pts))


func knock(e: Enemy, from_x: float) -> void:
	if not e.alive:
		return
	e.defeat("knock", from_x)
	Sfx.play("stomp", 1.4)
	Game.add_score(200)
	fx.popup(e.center() + Vector2(0, 1), "200")
	fx.burst(e.center(), Color("ffcf33"), 12, 6.0)


func _hazards() -> void:
	for h in hazards:
		if h.overlaps_body(player):
			player.hurt(Tuning.m(h.global_position).x + 0.5)


func _beef_tick(delta: float) -> void:
	if Game.beef_time <= 0.0:
		player.rig.self_modulate = Color.WHITE
		return
	var p := 0.5 + 0.5 * sin(_time * 14.0)
	player.rig.self_modulate = Color(1.0, 0.8 + p * 0.2, 0.6 + p * 0.4)
	_beef_fx_t -= delta
	if _beef_fx_t <= 0.0:
		_beef_fx_t = 0.12
		fx.burst(player.center(), Color("ffb030"), 4, 2.0, 1.0)


# ============================================================ area effects
func bark(pos: Vector2, radius: float) -> void:
	fx.ring(pos, radius)
	fx.ring(pos, radius * 0.6, Color("ffffff"))
	shake(0.25)
	companion.bark()
	for e in enemies:
		if is_instance_valid(e) and e.alive and e.center().distance_to(pos) < radius:
			knock(e, pos.x)
	for b in get_tree().get_nodes_in_group("blocks"):
		var blk := b as Block
		if blk and blk.pos_m().distance_to(pos) < radius * 0.75:
			blk.smash(player)
	for i in Tuning.LETTER_POOL:
		if _letter_on[i] and _letter_pos[i].distance_to(pos) < radius:
			_pop_letter(i)
	if boss and is_instance_valid(boss) and boss.alive() and boss.center().distance_to(pos) < radius * 1.5:
		boss.bark_hit()


func pound_impact(pos: Vector2) -> void:
	shake(0.45)
	fx.ring(pos + Vector2(0, 0.1), Tuning.POUND_RADIUS, Color("e8dcc0"))
	fx.dust(pos + Vector2(-0.6, 0))
	fx.dust(pos + Vector2(0.6, 0))
	for e in enemies:
		if is_instance_valid(e) and e.alive:
			var d := e.pos_m() - pos
			if absf(d.x) < Tuning.POUND_RADIUS and absf(d.y) < 1.2:
				knock(e, pos.x)


func shake(amount: float) -> void:
	if camera:
		camera.shake(amount)


## Treat block bumped from below: knock out enemies and collect bones sitting on top.
func bump_above(block: Block) -> void:
	var top := block.pos_m() + Vector2(0, 0.5)
	for e in enemies:
		if is_instance_valid(e) and e.alive and absf(e.pos_m().x - top.x) < 0.9 and absf(e.pos_m().y - top.y) < 0.4:
			knock(e, top.x)
	for p in pickups.duplicate():
		if not p.collected and absf(p.pos_m().x - top.x) < 0.8 and absf(p.pos_m().y - (top.y + 0.6)) < 0.7:
			p.collected = true
			collect(p)
			p.queue_free()


func spawn_from_block(contents: String, pos: Vector2) -> void:
	if contents == "bone":
		Game.add_bones(1)
		Sfx.play("bone", randf_range(0.97, 1.05))
		fx.burst(pos + Vector2(0, 0.6), Color("fff3dc"), 6, 5.0)
		fx.popup(pos + Vector2(0, 1.0), "+1", Color("fff3dc"))
		return
	Sfx.play("bump", 1.3)
	var p := _add_pickup(contents, pos)
	p.rise_from_block()


func collect(p: Pickup) -> void:
	pickups.erase(p)
	var at := p.pos_m()
	match p.kind:
		"bone":
			Game.add_bones(1)
			Sfx.play("bone", randf_range(0.97, 1.05))
			fx.burst(at, Color("fff3dc"), 5, 3.0)
		"heart":
			if Game.hearts < Tuning.MAX_HEARTS:
				Game.hearts += 1
			else:
				Game.add_score(1000)
			Sfx.play("powerup")
			fx.popup(at + Vector2(0, 1), "+HEART", Color("ff6b8a"))
			Game.changed.emit()
		"steak":
			Game.beef_time = Tuning.BEEF_TIME
			Game.add_score(Tuning.SCORE_POWERUP)
			Sfx.play("powerup")
			Game.toast.emit("BEEF MODE!", Color("ff7a3a"))
		"collar":
			Game.shield = true
			Game.add_score(Tuning.SCORE_POWERUP)
			Sfx.play("powerup")
			Game.toast.emit("Super Cape Shield!", Color("4aa3ff"))
		"oneup":
			Game.add_life()
			fx.popup(at + Vector2(0, 1), "1UP", Color("5fd35f"))
		"tag":
			var got: Array = Game.tags_for(level_id)
			got[p.tag_index] = true
			Game.add_score(Tuning.SCORE_TAG)
			Sfx.play("tag")
			var n := 0
			for g in got:
				if g:
					n += 1
			Game.toast.emit("J3B Tag  %d / 3" % n, Color("ffcf33"))
			fx.burst(at, Color("ffcf33"), 24, 7.0)
	Game.changed.emit()


# ===================================================================== boss
func _arena_check() -> void:
	if boss == null or _arena_closed or not is_instance_valid(boss):
		return
	var b: Dictionary = def["boss"]
	if player.pos_m().x > float(b["arena_min"]) + 3.0:
		_arena_closed = true
		for wx in [float(b["arena_min"]) - 0.5, float(b["arena_max"]) + 0.5]:
			var wall := StaticBody2D.new()
			wall.collision_layer = 1
			wall.position = Tuning.px(Vector2(wx, 8.0))
			var cs := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(1.0, 20.0) * Tuning.PX
			cs.shape = box
			wall.add_child(cs)
			var vis := Tiled.new().setup(box.size, Pix.hazard(), Pix.hazard(), true)
			vis.position = -box.size * 0.5
			wall.add_child(vis)
			add_child(wall)
			_arena_walls.append(wall)
		camera.lock_x = (float(b["arena_min"]) + float(b["arena_max"])) * 0.5
		Game.boss_hp = boss.hp
		Game.boss_max = boss.hp
		Game.boss_name = boss.spec["name"]
		Game.changed.emit()
		Game.toast.emit(boss.spec["intro"], Color("ff4f4f"))
		shake(0.4)
		get_tree().create_timer(1.2, false).timeout.connect(_activate_boss)


func _activate_boss() -> void:
	if is_instance_valid(boss):
		boss.activate()


func throw_letter(origin: Vector2, vel: Vector2) -> void:
	for i in Tuning.LETTER_POOL:
		if _letter_on[i] == 0:
			_letter_on[i] = 1
			_letter_vel[i] = vel
			_letter_pos[i] = origin
			_letters[i].position = Tuning.px(origin)
			_letters[i].visible = true
			return


func _update_letters(delta: float) -> void:
	if boss == null:
		return
	var floor_y: float = def["boss"]["y"]
	var pc := player.center()
	for i in Tuning.LETTER_POOL:
		if _letter_on[i] == 0:
			continue
		var lv := _letter_vel[i]
		lv.y -= Tuning.LETTER_GRAVITY * delta
		_letter_vel[i] = lv
		var lp := _letter_pos[i] + lv * delta
		_letter_pos[i] = lp
		var s := _letters[i]
		s.position = Tuning.px(lp)
		s.rotation += delta * 9.0
		if lp.distance_to(pc) < 0.8 and player.state != Player.State.DEAD:
			if not player.is_dashing():
				player.hurt(lp.x)
			_pop_letter(i)
		elif lp.y < floor_y + 0.2:
			_pop_letter(i)


func _pop_letter(i: int) -> void:
	_letter_on[i] = 0
	_letters[i].visible = false
	fx.burst(_letter_pos[i], Color("fff6e5"), 6, 3.0)


func boss_defeated() -> void:
	Game.boss_hp = -1
	Game.add_score(10000)
	Game.toast.emit(boss.spec["defeat"] if is_instance_valid(boss) else "Boss defeated!", Color("5fd35f"))
	Sfx.play("goal")
	for i in Tuning.LETTER_POOL:
		if _letter_on[i]:
			_pop_letter(i)
	if _arena_walls.size() > 1:
		_arena_walls[1].queue_free()
	camera.lock_x = NAN
	_goal = Goal.new()
	_goal.setup(def["goal"].x, def["goal"].y, self)
	add_child(_goal)
	fx.burst(_goal.pos_m() + Vector2(0, 4), Color("ffcf33"), 30, 9.0)


# ===================================================================== flow
func goal_reached(bonus: int) -> void:
	if _done:
		return
	_done = true
	player.reach_goal(_goal.pos_m().x + 4.0)
	Sfx.stop_music()
	Sfx.play("goal")
	Game.add_score(bonus)
	fx.popup(player.center() + Vector2(0, 1.5), str(bonus), Color("ffcf33"))
	get_tree().create_timer(3.0, false).timeout.connect(_emit_finished)


func _emit_finished() -> void:
	var time_bonus := int(maxf(0.0, Tuning.TIME_BONUS_PAR - Game.level_time) * 10.0)
	finished.emit({
		"level_id": level_id,
		"name": def["name"],
		"time": Game.level_time,
		"time_bonus": time_bonus,
		"tags": Game.tags_for(level_id).duplicate(),
	})


func player_dead() -> void:
	died.emit()


# ================================================================ autopilot
## Crude "attract mode" driver used for automated screenshots and tests.
func _autopilot() -> void:
	var p := player
	p.auto_x = 1.0
	var space := get_world_2d().direct_space_state
	var feet := p.pos_m()
	if not p.is_on_floor():
		# falling toward a pit: spend the double jump (Sniper) to recover
		if p.v.y < -2.0 and p._air_jumps > 0:
			_ray_q.from = Tuning.px(feet + Vector2(1.2, 0.0))
			_ray_q.to = Tuning.px(feet + Vector2(1.2, -12.0))
			if space.intersect_ray(_ray_q).is_empty():
				p.auto_jump = true
		return
	_ray_q.from = Tuning.px(feet + Vector2(1.8, 0.5))
	_ray_q.to = Tuning.px(feet + Vector2(1.8, -3.0))
	var gap := space.intersect_ray(_ray_q).is_empty()
	var threat := false
	for e in enemies:
		if is_instance_valid(e) and e.alive:
			var dx := e.pos_m().x - feet.x
			if dx > 0.0 and dx < 3.2 and absf(e.pos_m().y - feet.y) < 1.5:
				threat = true
				break
	if gap or threat or p.is_on_wall():
		p.auto_jump = true


## [texture, filter, scale, tint] for the current boss's projectile.
func _projectile_look() -> Array:
	var kind := "letter"
	if def.has("boss"):
		kind = Bosses.get_spec(def["boss"].get("id", "mailman"))["projectile"]
	match kind:
		"dust":
			return _sprite_look("enemy_dustBunny", 0.7, Color.WHITE)
		"snow":
			return _sprite_look("enemy_snowball", 0.8, Color.WHITE)
		"orb":
			return [Pix.soft(), CanvasItem.TEXTURE_FILTER_LINEAR, Vector2.ONE * 0.9, Color(1.6, 0.25, 0.5)]
	return [Pix.envelope(), CanvasItem.TEXTURE_FILTER_NEAREST, Vector2.ONE * Pix.SCALE, Color.WHITE]


func _sprite_look(name: String, size_m: float, tint: Color) -> Array:
	var tex := Art.sprite(name)
	var k := size_m * Tuning.PX / maxf(tex.get_width(), tex.get_height())
	return [tex, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, Vector2(k, k), tint]
