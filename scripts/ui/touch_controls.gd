class_name TouchControls
extends CanvasLayer
## On-screen controls for phones and tablets. Each button is a TouchScreenButton
## bound to an input action, so gameplay code reads touch exactly like keys.
## Multi-touch: hold RIGHT and tap JUMP at the same time. Left/right/down use
## passby_press so a thumb can slide between them.
## Layout is recomputed whenever the viewport changes (rotation, resize):
## d-pad bottom-left, JUMP / ability / SWAP bottom-right, pause top-left.

signal pause_pressed

const INK := Color("2a1f1a")

var _buttons := {}       ## name -> TouchScreenButton
var _labels := {}        ## name -> Label
var _active := false
var enabled := false     ## true on touch devices (or with --touch for testing)


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args() \
		or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
	Game.touch = enabled
	_add("left", "move_left", 84, "arrow_left", true)
	_add("right", "move_right", 84, "arrow_right", true)
	_add("down", "move_down", 58, "arrow_down", true)
	_add("jump", "jump", 104, "JUMP", false)
	_add("ability", "ability", 78, "DASH", false)
	_add("swap", "swap", 60, "SWAP", false)
	_add("pause", "", 40, "pause", false)
	_buttons["pause"].pressed.connect(func(): pause_pressed.emit())
	get_viewport().size_changed.connect(_layout)
	Game.changed.connect(_refresh)
	_layout()
	_refresh()
	set_active(false)


func set_active(on: bool) -> void:
	_active = on
	visible = enabled and on


func _refresh() -> void:
	var spec := Dogs.get_spec(Game.lead_dog)
	_labels["ability"].text = "DASH" if spec["ability"] == "dash" else "BARK"
	var glow: Color = spec["glow"]
	_buttons["ability"].modulate = Color(1, 1, 1).lerp(glow, 0.35)


func _add(id: String, action: String, radius: int, glyph: String, passby: bool) -> void:
	var b := TouchScreenButton.new()
	var rr := radius / 2           # drawn at half size, shown at 2x (chunky pixel edge)
	b.scale = Vector2(2, 2)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.texture_normal = _disc(rr, Color(1, 1, 1, 0.22), glyph)
	b.texture_pressed = _disc(rr, Color(1, 0.85, 0.35, 0.55), glyph)
	var shape := CircleShape2D.new()
	shape.radius = rr * 1.15      # a little forgiving around the edge
	b.shape = shape
	b.shape_centered = true
	b.passby_press = passby
	if action != "":
		b.action = action
	b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	add_child(b)
	_buttons[id] = b
	if not glyph.begins_with("arrow") and glyph != "pause":
		var l := Label.new()
		l.text = glyph
		l.add_theme_font_size_override("font_size", int(rr * 0.42))
		l.add_theme_color_override("font_color", Color("fff6e5"))
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(rr * 2, rr * 2)
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		_labels[id] = l


## Translucent disc with an ink ring and an optional drawn icon.
func _disc(r: int, fill: Color, glyph: String) -> Texture2D:
	var d := r * 2
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(r, r)
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if dist <= r - 0.5:
				img.set_pixel(x, y, Color(INK, 0.75) if dist > r - 3 else fill)
	var ink := Color(1, 1, 1, 0.9)
	match glyph:
		"arrow_left", "arrow_right", "arrow_down":
			var s := r * 0.42
			for y in d:
				for x in d:
					var p := Vector2(x, y) - c
					if glyph == "arrow_left":
						p.x = -p.x
					elif glyph == "arrow_down":
						p = Vector2(p.y, p.x)
					# right-pointing triangle
					if p.x > -s * 0.6 and p.x < s and absf(p.y) < (s - p.x) * 0.75:
						img.set_pixel(x, y, ink)
		"pause":
			var w := int(r * 0.22)
			var h := int(r * 0.9)
			img.fill_rect(Rect2i(r - w - w / 2 - 2, r - h / 2, w, h), ink)
			img.fill_rect(Rect2i(r + w / 2 + 2, r - h / 2, w, h), ink)
	return ImageTexture.create_from_image(img)


func _place(id: String, center: Vector2) -> void:
	var b: TouchScreenButton = _buttons[id]
	var r := b.texture_normal.get_width() * 0.5 * b.scale.x
	b.position = center - Vector2(r, r)


func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	var m := 30.0
	var by := s.y - m - 92.0
	_place("left", Vector2(m + 84, by))
	_place("right", Vector2(m + 84 + 190, by))
	_place("down", Vector2(m + 84 + 95, by - 150))
	_place("jump", Vector2(s.x - m - 104, by - 8))
	if s.x < s.y:
		# narrow (portrait): stack the action buttons above the jump button
		_place("ability", Vector2(s.x - m - 250, by - 170))
		_place("swap", Vector2(s.x - m - 64, by - 250))
	else:
		_place("ability", Vector2(s.x - m - 104 - 200, by + 10))
		_place("swap", Vector2(s.x - m - 80, by - 196))
	_place("pause", Vector2(m + 40, 182))
