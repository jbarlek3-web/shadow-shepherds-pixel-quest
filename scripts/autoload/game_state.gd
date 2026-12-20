extends Node
## Autoload "Game": run state (lives, score, bones, hearts), persistent save data,
## and input-map setup. Emits `changed` whenever HUD-visible values change so the
## UI can update event-driven instead of polling every frame.

signal changed
signal toast(text: String, color: Color)

const SAVE_VERSION := 2
const SAVE_PATH := "user://save.json"

# --- Persistent -------------------------------------------------------------
var unlocked := 1
var best := {}          ## level_id -> {score, time, tags:[bool,bool,bool]}
var lead_dog := "sniper"
var music_on := true

# --- Run state --------------------------------------------------------------
var lives := Tuning.START_LIVES
var score := 0
var bones := 0
var hearts := Tuning.MAX_HEARTS
var level_index := 0
var level_time := 0.0
var run_tags := {}      ## level_id -> [bool,bool,bool] collected this run
var checkpoint_x := NAN
var beef_time := 0.0
var shield := false
var ability_ready := 1.0
var boss_hp := -1
var boss_max := 0
var boss_name := "THE MAILMAN"
var portrait := false     ## set by Main when the screen is taller than wide
var touch := false        ## on-screen touch controls are in use


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_save()


# ---------------------------------------------------------------- run helpers
func new_run(start_level: int) -> void:
	lives = Tuning.START_LIVES
	score = 0
	bones = 0
	hearts = Tuning.MAX_HEARTS
	level_index = start_level
	run_tags = {}
	reset_level_progress()
	changed.emit()


func reset_level_progress() -> void:
	level_time = 0.0
	checkpoint_x = NAN
	beef_time = 0.0
	shield = false
	boss_hp = -1


func add_score(amount: int) -> void:
	score += amount
	changed.emit()


func add_bones(n: int) -> void:
	bones += n
	score += n * Tuning.SCORE_BONE
	while bones >= Tuning.BONES_PER_LIFE:
		bones -= Tuning.BONES_PER_LIFE
		add_life()
	changed.emit()


func add_life() -> void:
	lives += 1
	Sfx.play("oneup")
	toast.emit("1UP!", Color("5fd35f"))
	changed.emit()


func tags_for(level_id: String) -> Array:
	if not run_tags.has(level_id):
		var saved: Array = best.get(level_id, {}).get("tags", [false, false, false])
		run_tags[level_id] = saved.duplicate()
	return run_tags[level_id]


# ------------------------------------------------------------------- saving
func record_level(level_id: String, level_score: int, time: float, tags: Array) -> void:
	var prev: Dictionary = best.get(level_id, {"score": 0, "time": 99999.0, "tags": [false, false, false]})
	var merged_tags := []
	for i in 3:
		merged_tags.append(bool(prev["tags"][i]) or bool(tags[i]))
	best[level_id] = {
		"score": maxi(int(prev["score"]), level_score),
		"time": minf(float(prev["time"]), time),
		"tags": merged_tags,
	}
	save()


func save() -> void:
	var data := {
		"version": SAVE_VERSION,
		"unlocked": unlocked,
		"best": best,
		"lead_dog": lead_dog,
		"music_on": music_on,
	}
	# Atomic write: temp file -> rename, keeping one rolling backup.
	var tmp_path := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(abs_save, abs_save + ".bak")
		DirAccess.remove_absolute(abs_save)
	DirAccess.rename_absolute(abs_tmp, abs_save)


func load_save() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) != TYPE_DICTIONARY:
			push_warning("Save file %s unreadable, trying backup." % path)
			continue
		_apply_save(_migrate(parsed))
		return


func _migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	if v < 2:
		# v1 stored best as level_id -> score (int). Promote to the dictionary form.
		var old: Dictionary = d.get("best", {})
		var upgraded := {}
		for k in old:
			upgraded[k] = {"score": int(old[k]), "time": 99999.0, "tags": [false, false, false]}
		d["best"] = upgraded
		d["version"] = 2
	return d


func _apply_save(d: Dictionary) -> void:
	unlocked = clampi(int(d.get("unlocked", 1)), 1, 99)
	best = d.get("best", {})
	var dog := str(d.get("lead_dog", "sniper"))
	lead_dog = dog if Dogs.SPECS.has(dog) else "sniper"
	music_on = bool(d.get("music_on", true))


func wipe_save() -> void:
	unlocked = 1
	best = {}
	save()


# -------------------------------------------------------------------- input
func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("jump", [KEY_SPACE, KEY_W, KEY_UP, KEY_Z], [JOY_BUTTON_A])
	_bind("ability", [KEY_X, KEY_J, KEY_SHIFT], [JOY_BUTTON_X, JOY_BUTTON_B])
	_bind("swap", [KEY_TAB, KEY_E, KEY_C], [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER])
	_bind("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_bind("confirm", [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], [JOY_BUTTON_A])
	_bind("debug", [KEY_F3], [])


func _bind(action: String, keys: Array, buttons: Array, axis := -1, axis_dir := 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.35)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	if axis >= 0:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axis
		jm.axis_value = axis_dir
		InputMap.action_add_event(action, jm)


