class_name Art
extends RefCounted
## Loads the pixel-art pack (assets/) once and caches it.
## Sprites were pre-cropped to their opaque bounds; here they get mipmaps so the
## big source frames stay clean when drawn at gameplay size.

static var _cache := {}


## Character / enemy / item / boss sprite, e.g. "keeley_idle", "enemy_cat", "item_steak".
static func sprite(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var src := load("res://assets/sprites/%s.png" % name) as Texture2D
	var tex: Texture2D = src
	if src:
		var img := src.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_cache[name] = tex
	return tex


## Seamless (mirrored) backdrop strip, letterbox already removed.
static func backdrop(name: String) -> Texture2D:
	var key := "bg_" + name
	if not _cache.has(key):
		_cache[key] = load("res://assets/bg/%s.png" % name)
	return _cache[key]


## Configure a Sprite2D so its bottom-centre sits on the node origin and the
## sprite is `height_px` tall (keeps aspect). Returns the applied scale.
static func fit(s: Sprite2D, tex: Texture2D, height_px: float) -> float:
	s.texture = tex
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sz := tex.get_size()
	var k := height_px / sz.y
	s.scale = Vector2(k, k)
	s.offset = Vector2(0, -sz.y * 0.5)
	return k
