extends Node2D
## Game flow state machine: TITLE -> PLAYING <-> PAUSED -> COMPLETE -> ... -> VICTORY,
## with GAMEOVER when lives run out. Owns the current Level and the UI.
##
## Command-line (after `--`):  --shots=<dir>  plays an autopilot tour and saves
## screenshots to <dir>, then quits. Used for automated visual checks.

enum Flow { TITLE, PLAYING, PAUSED, COMPLETE, GAMEOVER, VICTORY }

var ui: GameUI
var touch: TouchControls
var portrait := false
var level: Level
var flow := Flow.TITLE
var levels: Array = Levels.all()
var _shots_dir := ""
var autopilot_all := false    ## test-only: every spawned player is autopiloted


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = GameUI.new()
	add_child(ui)
	touch = TouchControls.new()
	add_child(touch)
	touch.pause_pressed.connect(_on_touch_pause)
	ui.playing_changed.connect(touch.set_active)
	get_tree().root.size_changed.connect(_fit_orientation)
	_fit_orientation()
	ui.play_pressed.connect(func(): start_level(clampi(Game.unlocked - 1, 0, 0), true))
	ui.level_chosen.connect(func(i: int): start_level(i, true))
	ui.resume_pressed.connect(_resume)
	ui.restart_pressed.connect(_restart)
	ui.title_pressed.connect(go_title)
	ui.continue_pressed.connect(_next_level)
	ui.quit_pressed.connect(func(): get_tree().quit())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
		if a == "--autotest":
			_autotest = true
	go_title()
	if _shots_dir != "":
		_run_shots()
	elif _autotest:
		_run_autotest()
	elif "--perf" in OS.get_cmdline_user_args():
		_run_perf()


## Rendering benchmark (windowed): autopilots each stage and prints FPS.
func _run_perf() -> void:
	autopilot_all = true
	await _wait(1.0)
	for i in levels.size():
		start_level(i, true)
		Game.lives = 99
		await _wait(2.0)
		var lo := 9999.0
		var sum := 0.0
		var n := 0
		for k in 12:
			await _wait(0.5)
			var f := Engine.get_frames_per_second()
			lo = minf(lo, f)
			sum += f
			n += 1
		print("[perf] %-9s avg %.0f fps  min %.0f  draws %d" % [levels[i]["id"], sum / n, lo,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if flow == Flow.PLAYING:
			_pause()
		elif flow == Flow.PAUSED:
			_resume()
		get_viewport().set_input_as_handled()


# ================================================================== flow
func go_title() -> void:
	get_tree().paused = false
	flow = Flow.TITLE
	_load_level(0, NAN, true)
	ui.show_screen("title")
	Sfx.play_music("meadow")


func start_level(i: int, new_run: bool) -> void:
	get_tree().paused = false
	if new_run:
		Game.new_run(i)
	Game.level_index = i
	Game.reset_level_progress()
	Game.hearts = Tuning.MAX_HEARTS
	_load_level(i, NAN, false)
	flow = Flow.PLAYING
	ui.show_hud()
	ui.show_toast(levels[i]["name"], Color("fff6e5"))


func _load_level(i: int, spawn_x: float, title: bool) -> void:
	if level:
		remove_child(level)
		level.queue_free()
	level = Level.new()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	level.setup(levels[i], spawn_x, title)
	add_child(level)
	level.finished.connect(_on_finished)
	level.died.connect(_on_died)
	if autopilot_all and not title:
		level.player.autopilot = true
	ui.current_level_id = levels[i]["id"]
	ui.set_level_name(levels[i]["name"])
	Game.changed.emit()


func _pause() -> void:
	flow = Flow.PAUSED
	get_tree().paused = true
	Sfx.play("pause")
	ui.show_screen("pause")


func _resume() -> void:
	flow = Flow.PLAYING
	get_tree().paused = false
	ui.show_hud()


func _restart() -> void:
	if flow == Flow.GAMEOVER:
		start_level(Game.level_index, true)
	else:
		start_level(Game.level_index, false)


func _on_died() -> void:
	Game.lives -= 1
	Game.changed.emit()
	if Game.lives <= 0:
		flow = Flow.GAMEOVER
		Sfx.stop_music()
		ui.show_gameover()
		return
	# respawn from the last checkpoint with full hearts; power-ups are lost
	Game.hearts = Tuning.MAX_HEARTS
	Game.beef_time = 0.0
	Game.shield = false
	var cp := Game.checkpoint_x
	_load_level(Game.level_index, cp, false)
	ui.show_hud()


func _on_finished(result: Dictionary) -> void:
	Game.add_score(result["time_bonus"])
	Game.unlocked = maxi(Game.unlocked, mini(Game.level_index + 2, levels.size()))
	Game.record_level(result["level_id"], Game.score, result["time"], result["tags"])
	if Game.level_index >= levels.size() - 1:
		flow = Flow.VICTORY
		ui.show_victory()
		Sfx.play("oneup")
	else:
		flow = Flow.COMPLETE
		ui.show_complete(result)


func _next_level() -> void:
	start_level(Game.level_index + 1, false)


# ============================================================ screenshots
## Screenshot tour (windowed): title, stage select, then every stage mid-run.
## With --only=<id> only that stage (and its boss) is captured.
func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	await _wait(2.5)
	await _shot("01_title")
	if only == "":
		ui._open_select()
		await _wait(0.4)
		await _shot("02_level_select")
	for i in levels.size():
		var d: Dictionary = levels[i]
		if only != "" and d["id"] != only:
			continue
		start_level(i, true)
		Game.lives = 99
		level.player.autopilot = true
		await _wait(3.4)
		await _shot("%02d_%s" % [i + 3, d["id"]])
		if d.has("boss"):
			_load_level(i, _arena_checkpoint(d), false)
			level.player.autopilot = true
			await _wait(4.0)
			level.player.autopilot = false
			await _wait(1.6)
			await _shot("%02d_%s_boss" % [i + 3, d["id"]])
	if only == "":
		start_level(0, true)
		Game.lives = 99
		level.player.set_lead("keeley")
		level.player.autopilot = true
		await _wait(1.6)
		level.player._use_ability(true)
		await _wait(0.12)
		await _shot("90_keeley_bark")
		_pause()
		await _wait(0.3)
		await _shot("91_pause")
	get_tree().quit()


func _arena_checkpoint(d: Dictionary) -> float:
	var cps: Array = d["checkpoints"]
	return float(cps[-1].x)


## Headless smoke test (run with --headless --fixed-fps 60 -- --autotest):
## autopilots every non-boss stage and reports how far it got; for boss stages it
## spawns at the arena checkpoint, fights with scripted stomps and checks that the
## stage finishes. The last stage must end in VICTORY.
var _autotest := false
var _traverse := "--traverse" in OS.get_cmdline_user_args()   ## damage-proof autopilot: tests layout only
var _trace := "--trace" in OS.get_cmdline_user_args()
var _finished_count := 0


func _run_autotest() -> void:
	var ok := true
	autopilot_all = true
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for i in levels.size():
		var d: Dictionary = levels[i]
		if only != "" and d["id"] != only:
			continue
		if _traverse:
			Game.lead_dog = "sniper"
		start_level(i, true)
		Game.lives = 99
		if not d.has("boss"):
			var best_x := 0.0
			for s in 70:
				await _wait(1.0)
				if _traverse and is_instance_valid(level) and is_instance_valid(level.player):
					level.player._invuln = 5.0
				if _trace and is_instance_valid(level) and is_instance_valid(level.player):
					print("    t=%d %s v=%s floor=%s wall=%s" % [s, level.player.pos_m(), level.player.v, level.player.is_on_floor(), level.player.is_on_wall()])
				if is_instance_valid(level) and is_instance_valid(level.player):
					best_x = maxf(best_x, level.player.pos_m().x)
				if flow == Flow.COMPLETE:
					break
			print("[autotest] %-9s reached x=%.1f / goal %.0f  %s" % [d["id"], best_x, d["goal"].x, "CLEAR" if flow == Flow.COMPLETE else "not cleared by autopilot"])
			continue
		# --- boss stage: run the approach, then a scripted fight from the arena checkpoint
		var best := 0.0
		for s in 40:
			await _wait(1.0)
			if _traverse and is_instance_valid(level) and is_instance_valid(level.player):
				level.player._invuln = 5.0
			if is_instance_valid(level) and is_instance_valid(level.player):
				best = maxf(best, level.player.pos_m().x)
			if best > _arena_checkpoint(d):
				break
		print("[autotest] %-9s approach reached x=%.1f (arena checkpoint %.0f)" % [d["id"], best, _arena_checkpoint(d)])
		Game.lives = 99
		_load_level(i, _arena_checkpoint(d), false)
		level.player.autopilot = true
		await _wait(3.0)
		level.player.autopilot = false
		var boss := level.boss
		var stomps := 0
		for tries in 80:
			await _wait(0.5)
			if not is_instance_valid(boss) or not boss.alive():
				break
			if boss.state == Boss.S.PATROL:
				boss.stun(Tuning.BOSS_STUN)   # emulate a bark/charge stun
			if boss.is_stunned():
				Game.hearts = Tuning.MAX_HEARTS
				level.player.global_position = boss.global_position + Tuning.px(Vector2(0, float(boss.spec["height"]) + 1.5))
				level.player.v = Vector2(0, -5)
				await _wait(0.6)
				stomps += 1
		var alive := is_instance_valid(boss) and boss.alive()
		level.player.autopilot = true
		for s in 30:
			await _wait(0.5)
			if flow == Flow.COMPLETE or flow == Flow.VICTORY:
				break
		var cleared := flow == Flow.COMPLETE or flow == Flow.VICTORY
		print("[autotest] %-9s boss=%s stomps=%d defeated=%s cleared=%s" % [d["id"], boss.spec["name"] if is_instance_valid(boss) else "-", stomps, not alive, cleared])
		if alive or not cleared:
			ok = false
	print("[autotest] final flow=%s score=%d" % [Flow.keys()[flow], Game.score])
	if flow != Flow.VICTORY:
		ok = false
	print("[autotest] RESULT: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)

func _wait(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shots_dir.path_join(file + ".png"))
	print("shot: ", file)


# =========================================================== orientation
## Landscape keeps the 1280x720 design. Portrait (phones held upright) switches
## to a 760-wide design so the dogs stay big; the extra height goes below the
## ground line where the touch controls sit. Camera and backdrop read the live
## viewport size, so rotating mid-game just works.
func _fit_orientation() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0 or win.y <= 0:
		return
	var p := win.y > win.x * 1.05
	var root := get_tree().root
	var want := Vector2i(760, 1280) if p else Vector2i(1280, 720)
	if root.content_scale_size != want:
		root.content_scale_size = want
	portrait = p
	Game.portrait = p


func _on_touch_pause() -> void:
	if flow == Flow.PLAYING:
		_pause()
