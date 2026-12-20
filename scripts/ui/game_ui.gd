class_name GameUI
extends CanvasLayer
## All 2D UI, built in code: HUD, toasts, and the menu screens.
## "Saturday Cartridge" style: cream sticker cards, thick charcoal outlines,
## amber accents. Emits intent signals; Main decides what they mean.

signal play_pressed
signal level_chosen(index: int)
signal resume_pressed
signal restart_pressed
signal title_pressed
signal continue_pressed
signal quit_pressed
signal playing_changed(on: bool)   ## true while the HUD (gameplay) is showing

const CREAM := Color("fff6e5")
const INK := Color("3b2f2a")
const AMBER := Color("f59e0b")
const SHADOW_GOLD := Color("ffcf33")
const SHEP_CYAN := Color("4de3ff")

var _font: SystemFont
var _root: Control
var _hud: Control
var _screens := {}
var _toast: Label
var _toast_t := 0.0

var _score: Label
var _bones: Label
var _lives: Label
var _time: Label
var _level_name: Label
var _dog_name: Label
var _dog_ability: Label
var _ability_bar: ProgressBar
var _beef_bar: ProgressBar
var _hearts: HudIcons
var _tags: HudIcons
var _boss_box: Control
var _boss_bar: ProgressBar
var _boss_label: Label
var _debug: Label
var _debug_on := false
var _tally: Label
var _gameover_score: Label
var _victory_score: Label
var _select_grid: GridContainer
var _music_btn: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Impact", "Arial"])
	_font.font_weight = 900
	var theme := Theme.new()
	theme.default_font = _font
	theme.default_font_size = 22
	_root = Control.new()
	_root.theme = theme
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_hud()
	_build_toast()
	_build_title()
	_build_select()
	_build_howto()
	_build_pause()
	_build_complete()
	_build_gameover()
	_build_victory()
	_build_debug()
	Game.changed.connect(_refresh)
	Game.toast.connect(show_toast)
	show_screen("title")


# =============================================================== helpers
func _label(text: String, size := 22, col := INK, outline := 0, outline_col := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_col)
	return l


func _card(col := CREAM, border := 6, radius := 22) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = INK
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(8, 8)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	return p


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 58)
	b.add_theme_font_size_override("font_size", 26)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": CREAM, "hover": Color("ffe2a8"), "pressed": AMBER, "focus": SHADOW_GOLD, "disabled": Color("d8d0c0")}[st]
		sb.border_color = INK
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(16)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_color_override("font_disabled_color", Color("9a8f84"))
	b.pressed.connect(func(): Sfx.play("select"))
	b.pressed.connect(cb)
	b.focus_entered.connect(func(): Sfx.play("select", 1.5, -10.0))
	return b


func _screen(id: String, dim := true) -> Control:
	var s := Control.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.visible = false
	if dim:
		var bg := ColorRect.new()
		bg.color = Color(0.1, 0.07, 0.06, 0.55)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		s.add_child(bg)
	_root.add_child(s)
	_screens[id] = s
	return s


func _centered(parent: Control, child: Control) -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	cc.add_child(child)


func show_screen(id: String) -> void:
	for k in _screens:
		_screens[k].visible = k == id
	_hud.visible = id == "" or id == "pause"
	playing_changed.emit(id == "")
	if id == "":
		return
	var first := _find_button(_screens[id])
	if first:
		first.grab_focus.call_deferred()


func _find_button(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and not (c as Button).disabled:
			return c
		var r := _find_button(c)
		if r:
			return r
	return null


func show_hud() -> void:
	show_screen("")
	_refresh()


# =================================================================== HUD
func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud)

	# --- left card: lead dog, hearts, ability
	var left := _card(CREAM, 5, 18)
	left.position = Vector2(20, 16)
	_hud.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	left.add_child(lv)
	var name_row := HBoxContainer.new()
	lv.add_child(name_row)
	_dog_name = _label("SHADOW", 26)
	name_row.add_child(_dog_name)
	_dog_ability = _label("Smoke Dash", 16, Color("7a6a60"))
	_dog_ability.size_flags_vertical = Control.SIZE_SHRINK_END
	name_row.add_child(_dog_ability)
	_hearts = HudIcons.new()
	_hearts.custom_minimum_size = Vector2(170, 34)
	lv.add_child(_hearts)
	_ability_bar = _bar(Color("3a3550"), Vector2(220, 12))
	lv.add_child(_ability_bar)
	_beef_bar = _bar(Color("ff7a3a"), Vector2(220, 10))
	lv.add_child(_beef_bar)

	# --- right card: bones, lives, time, tags
	var right := _card(CREAM, 5, 18)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position = Vector2(-20, 16)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hud.add_child(right)
	var rv := VBoxContainer.new()
	right.add_child(rv)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 22)
	rv.add_child(r1)
	_bones = _label("BONES 0", 22)
	r1.add_child(_bones)
	_lives = _label("x3", 22, Color("c0392b"))
	r1.add_child(_lives)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 18)
	rv.add_child(r2)
	_time = _label("0:00", 20, Color("7a6a60"))
	r2.add_child(_time)
	_tags = HudIcons.new()
	_tags.mode = HudIcons.Mode.TAGS
	_tags.custom_minimum_size = Vector2(120, 30)
	r2.add_child(_tags)

	# --- top center: score + level name
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-160, 12)
	top.custom_minimum_size = Vector2(320, 0)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	_hud.add_child(top)
	_score = _label("000000", 40, CREAM, 14)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_score)
	_level_name = _label("", 18, CREAM, 10)
	_level_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_level_name)

	# --- boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_box.position = Vector2(-260, -90)
	_boss_box.custom_minimum_size = Vector2(520, 0)
	_hud.add_child(_boss_box)
	_boss_label = _label("THE MAILMAN", 26, CREAM, 12)
	var bl := _boss_label
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(bl)
	_boss_bar = _bar(Color("d93a2b"), Vector2(520, 22))
	_boss_box.add_child(_boss_bar)
	_boss_box.visible = false

	var hint := _label("Move A/D   Jump SPACE   Ability X   Swap dog TAB   Pause ESC", 15, CREAM, 8)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(20, -34)
	hint.modulate.a = 0.75
	hint.visible = not (DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args() or OS.has_feature("web_android") or OS.has_feature("web_ios"))
	_hud.add_child(hint)


func _bar(col: Color, sz: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = sz
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("d8cbb5")
	bg.border_color = INK
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(6)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b


func set_level_name(text: String) -> void:
	_level_name.text = text


func _refresh() -> void:
	_score.text = "%06d" % Game.score
	_bones.text = "BONES %d" % Game.bones
	_lives.text = "LIVES %d" % Game.lives
	var t := int(Game.level_time)
	_time.text = "%d:%02d" % [t / 60, t % 60]
	_hearts.set_values(Game.hearts, Tuning.MAX_HEARTS, Game.shield)
	var spec := Dogs.get_spec(Game.lead_dog)
	_dog_name.text = String(spec["name"]).to_upper() + "  "
	_dog_name.add_theme_color_override("font_color", INK)
	_dog_ability.text = spec["ability_name"]
	var fill := _ability_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = SHADOW_GOLD if Game.lead_dog == "sniper" else SHEP_CYAN
	var got := 0
	var lid := _current_level_id()
	if lid != "":
		for g in Game.tags_for(lid):
			if g:
				got += 1
	_tags.set_values(got, 3)
	_boss_box.visible = Game.boss_hp > 0
	_boss_label.text = Game.boss_name
	if Game.boss_max > 0:
		_boss_bar.value = float(Game.boss_hp) / float(Game.boss_max)


var current_level_id := ""


func _current_level_id() -> String:
	return current_level_id


func _process(delta: float) -> void:
	if _hud.visible:
		_ability_bar.value = Game.ability_ready
		_beef_bar.visible = Game.beef_time > 0.0
		_beef_bar.value = Game.beef_time / Tuning.BEEF_TIME
	if _toast_t > 0.0:
		_toast_t -= delta
		var a := clampf(_toast_t / 0.4, 0.0, 1.0)
		_toast.modulate.a = a
		_toast.scale = Vector2.ONE * (1.0 + maxf(0.0, _toast_t - 1.6) * 1.5)
		if _toast_t <= 0.0:
			_toast.visible = false
	if Input.is_action_just_pressed("debug"):
		_debug_on = not _debug_on
		_debug.visible = _debug_on
	if _debug_on:
		_debug.text = "FPS %d\nframe %.2f ms   physics %.2f ms\ndraw calls %d   objects %d\nnodes %d" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		]


# ================================================================= toast
func _build_toast() -> void:
	_toast = _label("", 54, SHADOW_GOLD, 18)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-400, 150)
	_toast.custom_minimum_size = Vector2(800, 80)
	_toast.pivot_offset = Vector2(400, 40)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.visible = false
	_root.add_child(_toast)


func show_toast(text: String, col := SHADOW_GOLD) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", col)
	_toast.visible = true
	_toast_t = 2.0


# ================================================================ screens
func _build_title() -> void:
	var s := _screen("title", false)
	var grad := ColorRect.new()
	grad.color = Color(0.05, 0.03, 0.08, 0.35)
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(grad)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	col.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	col.position = Vector2(70, 0)
	col.custom_minimum_size = Vector2(620, 720)
	s.add_child(col)
	var t1 := _label("THE SHADOW", 78, CREAM, 26)
	var t2 := _label("SHEPHERDS", 92, SHADOW_GOLD, 28)
	t2.rotation_degrees = -3
	var sub := _card(AMBER, 6, 14)
	sub.rotation_degrees = 2
	sub.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sub.add_child(_label("BACKYARD QUEST", 30, INK))
	col.add_child(t1)
	col.add_child(t2)
	col.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	col.add_child(spacer)
	col.add_child(_button("PLAY", func(): play_pressed.emit()))
	col.add_child(_button("LEVEL SELECT", _open_select))
	col.add_child(_button("HOW TO PLAY", func(): show_screen("howto")))
	_music_btn = _button("MUSIC: ON", _toggle_music)
	col.add_child(_music_btn)
	if not OS.has_feature("web"):
		col.add_child(_button("QUIT", func(): quit_pressed.emit()))
	_update_music_btn()
	# the stars of the show, facing each other
	var dogs := Control.new()
	dogs.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dogs.offset_left = -600
	dogs.offset_top = -380
	dogs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(dogs)
	for d in [["keeley_idle", Vector2(0, 40), false, 250.0], ["sniper_idle", Vector2(250, 0), true, 290.0]]:
		var tr := TextureRect.new()
		var tex := Art.sprite(d[0])
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.flip_h = d[2]
		var w: float = d[3] * tex.get_width() / tex.get_height()
		tr.size = Vector2(w, d[3])
		tr.position = d[1] + Vector2(0, 300.0 - d[3])
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dogs.add_child(tr)
	var credit := _label("Pixel edition  -  F3 debug overlay", 14, CREAM, 6)
	credit.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credit.offset_left = -360
	credit.offset_top = -34
	s.add_child(credit)


func _toggle_music() -> void:
	Game.music_on = not Game.music_on
	Game.save()
	_update_music_btn()
	if not Game.music_on:
		Sfx.stop_music()


func _update_music_btn() -> void:
	_music_btn.text = "MUSIC: ON" if Game.music_on else "MUSIC: OFF"


func _build_select() -> void:
	var s := _screen("select")
	var card := _card()
	_centered(s, card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)
	var h := _label("CHOOSE A STAGE", 34)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	_select_grid = GridContainer.new()
	_select_grid.columns = 2
	_select_grid.add_theme_constant_override("h_separation", 16)
	_select_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(_select_grid)
	v.add_child(_button("BACK", func(): show_screen("title")))


func _populate_select() -> void:
	for c in _select_grid.get_children():
		c.queue_free()
	var all := Levels.all()
	for i in all.size():
		var d: Dictionary = all[i]
		var locked := i + 1 > Game.unlocked
		var best: Dictionary = Game.best.get(d["id"], {})
		var tag_n := 0
		for g in best.get("tags", []):
			if g:
				tag_n += 1
		var txt := "%d. %s" % [i + 1, d["name"]]
		if locked:
			txt += "\n   LOCKED"
		elif best.is_empty():
			txt += "\n   NEW!"
		else:
			txt += "\n   Best %d   Tags %d/3" % [best["score"], tag_n]
		var b := _button(txt, func(): level_chosen.emit(i))
		b.custom_minimum_size = Vector2(380, 62)
		b.add_theme_font_size_override("font_size", 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = locked
		_select_grid.add_child(b)


func _build_howto() -> void:
	var s := _screen("howto")
	var card := _card()
	_centered(s, card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(_label("HOW TO PLAY", 40))
	var lines := [
		"Move ............ A / D  or  Arrows  or  Left stick",
		"Jump ............ SPACE / W / Z  (hold for higher)",
		"Ability ......... X / J / SHIFT",
		"Swap dogs ....... TAB / E  (tag-team any time!)",
		"Ground pound .... DOWN in the air (Keeley)",
		"Pause ........... ESC / P",
		"",
		"SNIPER - fast, double jump, Shadow Dash (invincible burst)",
		"KEELEY - big jump, Sonic Bark, ground pound, smashes bricks",
		"",
		"Stomp baddies, bump ? boxes, grab 100 bones for a 1UP.",
		"Steak = BEEF MODE.  Cape = one-hit shield.  Bacon = +1 heart.",
		"Find all 3 golden J3B tags hidden in every stage!",
		"Mowers, tires and saws can't be stomped - bark, dash or BEEF them.",
	]
	for l in lines:
		v.add_child(_label(l, 19))
	v.add_child(_button("BACK", func(): show_screen("title")))


func _build_pause() -> void:
	var s := _screen("pause")
	var card := _card()
	card.rotation_degrees = -1.5
	_centered(s, card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var h := _label("PAUSED", 48)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	v.add_child(_button("RESUME", func(): resume_pressed.emit()))
	v.add_child(_button("RESTART STAGE", func(): restart_pressed.emit()))
	v.add_child(_button("QUIT TO TITLE", func(): title_pressed.emit()))


func _build_complete() -> void:
	var s := _screen("complete")
	var card := _card()
	card.rotation_degrees = 1.5
	_centered(s, card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var h := _label("STAGE CLEAR!", 52, AMBER, 10)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	_tally = _label("", 24)
	v.add_child(_tally)
	v.add_child(_button("CONTINUE", func(): continue_pressed.emit()))


func show_complete(result: Dictionary) -> void:
	var t := int(result["time"])
	var tag_n := 0
	for g in result["tags"]:
		if g:
			tag_n += 1
	_tally.text = "%s\n\nTime  %d:%02d\nTime bonus  +%d\nJ3B tags  %d / 3\n\nScore  %06d" % [
		result["name"], t / 60, t % 60, result["time_bonus"], tag_n, Game.score]
	show_screen("complete")


func _build_gameover() -> void:
	var s := _screen("gameover")
	var card := _card(Color("2a2030"))
	_centered(s, card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var h := _label("GAME OVER", 58, Color("ff4f6d"), 12, Color("000000"))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	_gameover_score = _label("", 26, CREAM)
	_gameover_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_gameover_score)
	v.add_child(_button("TRY AGAIN", func(): restart_pressed.emit()))
	v.add_child(_button("TITLE", func(): title_pressed.emit()))


func show_gameover() -> void:
	_gameover_score.text = "Score %06d" % Game.score
	show_screen("gameover")


func _build_victory() -> void:
	var s := _screen("victory")
	var card := _card(SHADOW_GOLD)
	card.rotation_degrees = -2
	_centered(s, card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var h := _label("THE BLOCK IS SAFE!", 52)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	v.add_child(_label("From the backyard to the Shadow's lair, the whole block is safe.\nSniper and Keeley - the best dogs on the block.", 22))
	_victory_score = _label("", 34)
	_victory_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_victory_score)
	v.add_child(_button("BACK TO TITLE", func(): title_pressed.emit()))


func show_victory() -> void:
	_victory_score.text = "FINAL SCORE %06d" % Game.score
	show_screen("victory")


func _build_debug() -> void:
	_debug = _label("", 16, Color("aaffaa"), 6, Color("000000"))
	_debug.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_debug.position = Vector2(20, -150)
	_debug.visible = false
	_root.add_child(_debug)


func _open_select() -> void:
	_populate_select()
	show_screen("select")

