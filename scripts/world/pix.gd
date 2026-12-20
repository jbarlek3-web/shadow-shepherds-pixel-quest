class_name Pix
extends RefCounted
## Procedural pixel-art tiles drawn to match the sprite pack (chunky pixels, dark
## outlines, two-tone shading). Each texture is built once, cached, and drawn at
## SCALE x with nearest filtering so one texel = one 3x3 screen pixel.

const SCALE := 3.0
const OUT := Color("1e1714")

static var _cache := {}


static func _img(w: int, h: int, fill := Color(0, 0, 0, 0)) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	return img


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _tex(key: String, img: Image) -> Texture2D:
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func _rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r


# ====================================================================== ground
const GROUND := {
	"meadow": {"top": ["9be255", "5fb83a", "3f8a2c"], "dirt": ["a8703f", "8a5530", "6b3f22"], "style": "grass"},
	"park": {"top": ["b5ee6a", "73c947", "4a9a35"], "dirt": ["b5824e", "946539", "744a28"], "style": "grass"},
	"rooftops": {"top": ["6f7a99", "4d5675", "343a52"], "dirt": ["8a3b33", "6e2b26", "4a1c1a"], "style": "roof"},
	"depot": {"top": ["b8a58a", "8f7a60", "655341"], "dirt": ["6a4a36", "533827", "3b271c"], "style": "metal"},
	"kitchen": {"top": ["e0a865", "b97a43", "7a4a26"], "dirt": ["eef4fa", "7fb2dc", "5a8ab5"], "style": "checker"},
	"laundry": {"top": ["b8c8da", "8a9db3", "5d6f85"], "dirt": ["e3e9f0", "c5cfdb", "8d99a8"], "style": "tile"},
	"sewer": {"top": ["8fbf55", "5a8a3a", "355a28"], "dirt": ["76817a", "5a645e", "3a413d"], "style": "moss"},
	"snow": {"top": ["ffffff", "dbe9f5", "9fb8d0"], "dirt": ["93a8bd", "72869d", "526377"], "style": "grass"},
	"forest": {"top": ["5f9a55", "3a6b40", "234a2e"], "dirt": ["5e4a3a", "45362b", "2e241d"], "style": "grass"},
	"lair": {"top": ["55445a", "352a3a", "1e1722"], "dirt": ["3d2f3a", "2b212b", "1b141c"], "style": "rock"},
}


## Returns [top_tile, body_tile] (16x16 each) for a theme.
static func ground(theme: String) -> Array:
	var key := "ground_" + theme
	if _cache.has(key):
		return _cache[key]
	var g: Dictionary = GROUND.get(theme, GROUND["meadow"])
	var t := [Color(g["top"][0]), Color(g["top"][1]), Color(g["top"][2])]
	var d := [Color(g["dirt"][0]), Color(g["dirt"][1]), Color(g["dirt"][2])]
	var r := _rng(theme.hash())
	var top := _img(16, 16, d[1])
	var body := _img(16, 16, d[1])
	# body: speckled earth / brick
	if g["style"] == "checker":
		for y in 16:
			for x in 16:
				body.set_pixel(x, y, d[0] if ((x / 8) + (y / 8)) % 2 == 0 else d[1])
		for x in 16:
			_px(body, x, 7, d[2] if x % 8 > 5 else d[1].lerp(d[0], 0.3))
	elif g["style"] == "tile":
		for y in 16:
			for x in 16:
				var grout := x % 4 == 3 or y % 4 == 3
				body.set_pixel(x, y, d[2] if grout else (d[0] if (x / 4 + y / 4) % 3 else d[1]))
	elif g["style"] == "roof" or g["style"] == "moss":
		for y in 16:
			for x in 16:
				var row := y / 4
				var off := 4 if row % 2 == 1 else 0
				var mortar := y % 4 == 3 or (x + off) % 8 == 7
				body.set_pixel(x, y, d[2] if mortar else (d[0] if y % 4 == 0 else d[1]))
	else:
		for i in 22:
			_px(body, r.randi_range(0, 15), r.randi_range(0, 15), d[2] if i % 3 else d[0])
		for i in 3:
			var x := r.randi_range(1, 13)
			var y := r.randi_range(1, 13)
			_rect(body, x, y, 2, 2, d[2])
			_px(body, x, y, d[0])
	# top: copy body texture, then paint the cap
	top.blit_rect(body, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
	match g["style"]:
		"checker", "tile":
			_rect(top, 0, 0, 16, 4, t[1])
			_rect(top, 0, 0, 16, 1, t[0])
			_rect(top, 0, 3, 16, 1, t[2])
			_rect(top, 0, 4, 16, 1, OUT)
		"rock":
			_rect(top, 0, 0, 16, 5, t[1])
			_rect(top, 0, 0, 16, 1, t[0])
			for x in 16:
				_px(top, x, 5 + (x * 5) % 3 / 2, t[2])
			for p in [Vector2i(3, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 5), Vector2i(11, 1), Vector2i(12, 2), Vector2i(12, 3), Vector2i(13, 4), Vector2i(9, 9), Vector2i(10, 10), Vector2i(10, 11)]:
				_px(top, p.x, p.y, Color("ff3355"))
		"grass", "moss":
			_rect(top, 0, 0, 16, 5, t[1])
			_rect(top, 0, 0, 16, 1, t[0])
			for x in 16:
				var h := 5 + (1 if (x * 7 + 3) % 5 < 2 else 0) + (1 if (x * 3) % 7 == 0 else 0)
				_rect(top, x, 4, 1, h - 4, t[1])
				_px(top, x, h, t[2])
				if x % 4 == 1:
					_px(top, x, 1, t[0])
					_px(top, x, 2, t[0])
			for i in 5:
				_px(top, r.randi_range(0, 15), r.randi_range(2, 4), t[2])
		"roof":
			_rect(top, 0, 0, 16, 7, t[1])
			_rect(top, 0, 0, 16, 2, t[0])
			for x in range(0, 16, 4):
				_rect(top, x, 2, 1, 5, t[2])
			_rect(top, 0, 6, 16, 1, t[2])
			_rect(top, 0, 7, 16, 1, OUT)
		"metal":
			_rect(top, 0, 0, 16, 6, t[1])
			_rect(top, 0, 0, 16, 1, t[0])
			_rect(top, 0, 5, 16, 1, t[2])
			_px(top, 2, 2, t[2])
			_px(top, 13, 2, t[2])
			_px(top, 2, 3, t[0])
			_px(top, 13, 3, t[0])
			_rect(top, 0, 6, 16, 1, OUT)
			for i in 6:
				_px(top, r.randi_range(4, 11), r.randi_range(1, 4), Color("a0522d"))
	var out := [ImageTexture.create_from_image(top), ImageTexture.create_from_image(body)]
	_cache[key] = out
	return out


# =================================================================== platforms
## 16 x h tile for floating platforms.
static func platform(kind: String) -> Texture2D:
	var key := "plat_" + kind
	if _cache.has(key):
		return _cache[key]
	var img: Image
	match kind:
		"stone":
			img = _img(16, 10, Color("8d8d97"))
			_rect(img, 0, 0, 16, 2, Color("b4b4be"))
			_rect(img, 0, 8, 16, 2, Color("5d5d68"))
			_rect(img, 7, 2, 1, 6, Color("5d5d68"))
			_rect(img, 15, 2, 1, 6, Color("5d5d68"))
		"metal":
			img = _img(16, 10, Color("7d8aa0"))
			_rect(img, 0, 0, 16, 2, Color("b8c4d8"))
			_rect(img, 0, 8, 16, 2, Color("4a5468"))
			for x in [3, 12]:
				_px(img, x, 4, Color("4a5468"))
				_px(img, x, 5, Color("dfe6f2"))
			_rect(img, 0, 2, 16, 1, Color("f2b630"))
		"cloud":
			img = _img(16, 10)
			_rect(img, 0, 3, 16, 6, Color("ffffff"))
			for x in 16:
				var bump := 1 + int(absf(sin(float(x) * 0.8)) * 2.0)
				_rect(img, x, 3 - bump, 1, bump, Color("ffffff"))
				_px(img, x, 3 - bump - 1, OUT)
			_rect(img, 0, 7, 16, 2, Color("cfe3f5"))
			_rect(img, 0, 9, 16, 1, OUT)
		"chimney":
			img = _img(16, 16, Color("8a3b33"))
			for y in 16:
				for x in 16:
					var off := 4 if (y / 4) % 2 == 1 else 0
					if y % 4 == 3 or (x + off) % 8 == 7:
						img.set_pixel(x, y, Color("4a1c1a"))
					elif y % 4 == 0:
						img.set_pixel(x, y, Color("a5503f"))
		"ice":
			img = _img(16, 10, Color("a8dcf5"))
			_rect(img, 0, 0, 16, 2, Color("ffffff"))
			_rect(img, 0, 8, 16, 2, Color("5a9cc8"))
			for p in [Vector2i(3, 3), Vector2i(4, 4), Vector2i(11, 5), Vector2i(12, 6)]:
				_px(img, p.x, p.y, Color("ffffff"))
		"crumble":
			img = _wood(true)
		_:
			img = _wood(false)
	return _tex(key, img)


static func _wood(cracked: bool) -> Image:
	var img := _img(16, 10, Color("b97a43"))
	_rect(img, 0, 0, 16, 2, Color("e0a865"))
	_rect(img, 0, 8, 16, 2, Color("7a4a26"))
	_rect(img, 0, 4, 16, 1, Color("94592f"))
	_rect(img, 7, 2, 1, 6, Color("7a4a26"))
	_rect(img, 15, 2, 1, 6, Color("7a4a26"))
	_px(img, 3, 6, Color("5a3418"))
	_px(img, 11, 3, Color("5a3418"))
	if cracked:
		for p in [Vector2i(4, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(6, 5), Vector2i(12, 5), Vector2i(12, 6), Vector2i(13, 7)]:
			_px(img, p.x, p.y, Color("3a2010"))
	return img


# ====================================================================== blocks
static func block(kind: String) -> Texture2D:
	var key := "block_" + kind
	if _cache.has(key):
		return _cache[key]
	var img := _img(16, 16, OUT)
	match kind:
		"q":
			_rect(img, 1, 1, 14, 14, Color("f2b630"))
			_rect(img, 1, 1, 14, 1, Color("ffe08a"))
			_rect(img, 1, 1, 1, 14, Color("ffe08a"))
			_rect(img, 1, 14, 14, 1, Color("b9781a"))
			_rect(img, 14, 1, 1, 14, Color("b9781a"))
			for p in [Vector2i(2, 2), Vector2i(13, 2), Vector2i(2, 13), Vector2i(13, 13)]:
				_px(img, p.x, p.y, Color("b9781a"))
			# paw print
			var ink := Color("7a4a10")
			_rect(img, 6, 8, 4, 3, ink)
			_rect(img, 7, 7, 2, 5, ink)
			_px(img, 5, 6, ink)
			_px(img, 7, 5, ink)
			_px(img, 8, 5, ink)
			_px(img, 10, 6, ink)
			_rect(img, 5, 5, 1, 1, ink)
		"brick":
			_rect(img, 1, 1, 14, 14, Color("c0602f"))
			for y in range(1, 15):
				for x in range(1, 15):
					var off := 4 if ((y - 1) / 4) % 2 == 1 else 0
					if (y - 1) % 4 == 3 or (x - 1 + off) % 8 == 7:
						img.set_pixel(x, y, Color("5a2d1a"))
					elif (y - 1) % 4 == 0:
						img.set_pixel(x, y, Color("e08050"))
		_:   # used
			_rect(img, 1, 1, 14, 14, Color("8a6238"))
			_rect(img, 1, 1, 14, 1, Color("a67c4e"))
			_rect(img, 1, 14, 14, 1, Color("5e4226"))
			for p in [Vector2i(3, 3), Vector2i(12, 3), Vector2i(3, 12), Vector2i(12, 12)]:
				_px(img, p.x, p.y, Color("4a321c"))
	return _tex(key, img)


# ===================================================================== pickups
static func bone(golden := false) -> Texture2D:
	var key := "bone_g" if golden else "bone"
	if _cache.has(key):
		return _cache[key]
	var c := Color("6fe36f") if golden else Color("fff3dc")
	var sh := Color("3a9a3a") if golden else Color("d8c6a4")
	var img := _img(16, 9)
	# outline pass then fill
	for pass_i in 2:
		var col := OUT if pass_i == 0 else c
		var g := 1 if pass_i == 0 else 0
		_rect(img, 4 - g, 3 - g, 8 + g * 2, 3 + g * 2, col)
		for cx in [2, 13]:
			for cy in [2, 6]:
				_rect(img, cx - 1 - g, cy - 1 - g, 3 + g * 2, 2 + g * 2, col)
	_rect(img, 4, 5, 8, 1, sh)
	_px(img, 2, 6, sh)
	_px(img, 13, 6, sh)
	return _tex(key, img)


static func tag() -> Texture2D:
	if _cache.has("tag"):
		return _cache["tag"]
	var img := _img(14, 16)
	_rect(img, 2, 3, 10, 12, OUT)
	_rect(img, 1, 5, 12, 8, OUT)
	_rect(img, 3, 4, 8, 10, Color("ffcf33"))
	_rect(img, 2, 6, 10, 6, Color("ffcf33"))
	_rect(img, 3, 4, 8, 1, Color("fff1a8"))
	_rect(img, 2, 6, 1, 5, Color("fff1a8"))
	_rect(img, 4, 13, 7, 1, Color("c48a12"))
	_rect(img, 11, 6, 1, 6, Color("c48a12"))
	_rect(img, 6, 0, 2, 4, OUT)       # ring
	_px(img, 6, 5, OUT)
	_px(img, 7, 5, OUT)
	# star
	var s := Color("c48a12")
	_rect(img, 6, 7, 2, 5, s)
	_rect(img, 4, 9, 6, 1, s)
	_px(img, 5, 11, s)
	_px(img, 8, 11, s)
	return _tex("tag", img)


static func envelope() -> Texture2D:
	if _cache.has("env"):
		return _cache["env"]
	var img := _img(12, 9, OUT)
	_rect(img, 1, 1, 10, 7, Color("fff6e5"))
	for i in 5:
		_px(img, 1 + i, 1 + i / 2 + i / 2, Color("c9b89a"))
		_px(img, 10 - i, 1 + i / 2 + i / 2, Color("c9b89a"))
	_rect(img, 8, 2, 2, 2, Color("d93a2b"))
	return _tex("env", img)


# ======================================================================= props
static func spring() -> Texture2D:
	if _cache.has("spring"):
		return _cache["spring"]
	var img := _img(16, 12)
	_rect(img, 0, 0, 16, 4, OUT)
	_rect(img, 1, 1, 14, 2, Color("ff4f6d"))
	_rect(img, 1, 1, 14, 1, Color("ff9db0"))
	for y in range(4, 10):
		_rect(img, 4 + (y % 2) * 2, y, 6, 1, Color("9aa3b5") if y % 2 == 0 else Color("5d6578"))
	_rect(img, 1, 10, 14, 2, OUT)
	_rect(img, 2, 10, 12, 1, Color("3b2f2a"))
	return _tex("spring", img)


static func thorns() -> Texture2D:
	if _cache.has("thorns"):
		return _cache["thorns"]
	var img := _img(8, 10)
	for x in 8:
		var hh := 9 - absi(x - 3) * 2
		_rect(img, x, 10 - maxi(hh, 2), 1, maxi(hh, 2), Color("2f5a2a") if x != 3 else Color("4a8a3a"))
	_px(img, 3, 0, Color("ff4f6d"))
	_px(img, 3, 1, Color("ff4f6d"))
	_px(img, 7, 7, Color("ff4f6d"))
	return _tex("thorns", img)


static func hydrant() -> Texture2D:
	if _cache.has("hydrant"):
		return _cache["hydrant"]
	var img := _img(14, 18)
	var red := Color("d93a2b")
	var hi := Color("ff7a5c")
	_rect(img, 4, 0, 6, 3, OUT)
	_rect(img, 5, 1, 4, 2, Color("f2b630"))
	_rect(img, 2, 3, 10, 4, OUT)
	_rect(img, 3, 4, 8, 3, red)
	_rect(img, 3, 6, 8, 11, OUT)
	_rect(img, 4, 6, 6, 10, red)
	_rect(img, 4, 6, 1, 10, hi)
	_rect(img, 0, 8, 14, 4, OUT)
	_rect(img, 1, 9, 12, 2, Color("f2b630"))
	_rect(img, 1, 16, 12, 2, OUT)
	_rect(img, 2, 16, 10, 1, red)
	return _tex("hydrant", img)


static func bowl() -> Texture2D:
	if _cache.has("bowl"):
		return _cache["bowl"]
	var img := _img(16, 7)
	_rect(img, 0, 0, 16, 2, OUT)
	_rect(img, 1, 2, 14, 4, OUT)
	_rect(img, 2, 6, 12, 1, OUT)
	_rect(img, 1, 1, 14, 1, Color("8a5a2b"))
	_rect(img, 2, 2, 12, 3, Color("2f7de1"))
	_rect(img, 2, 2, 12, 1, Color("6fb0ff"))
	_rect(img, 3, 5, 10, 1, Color("1d4f99"))
	return _tex("bowl", img)


## Pennant flag (16x10). `col` is the cloth colour; a paw is stamped on it.
static func flag(col: Color, key: String) -> Texture2D:
	if _cache.has("flag_" + key):
		return _cache["flag_" + key]
	var img := _img(16, 10)
	for y in 10:
		var w := 16 - absi(y - 5) * 2
		_rect(img, 0, y, maxi(w, 1), 1, OUT)
		if y > 0 and y < 9:
			_rect(img, 0, y, maxi(w - 2, 0), 1, col)
	var ink := col.darkened(0.45)
	_rect(img, 4, 4, 3, 2, ink)
	_px(img, 3, 3, ink)
	_px(img, 5, 2, ink)
	_px(img, 7, 3, ink)
	return _tex("flag_" + key, img)


## Soft round particle (white) used by bursts and rings.
static func dot() -> Texture2D:
	if _cache.has("dot"):
		return _cache["dot"]
	var img := _img(4, 4, Color.WHITE)
	return _tex("dot", img)


## Radial soft glow (white centre fading out), 64x64.
static func soft() -> Texture2D:
	if _cache.has("soft"):
		return _cache["soft"]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_cache["soft"] = t
	return t


## Yellow/black caution stripes (8x8, tiles diagonally).
static func hazard() -> Texture2D:
	if _cache.has("hazard"):
		return _cache["hazard"]
	var img := _img(8, 8)
	for y in 8:
		for x in 8:
			img.set_pixel(x, y, Color("f2b630") if ((x + y) / 4) % 2 == 0 else Color("2a2420"))
	return _tex("hazard", img)
