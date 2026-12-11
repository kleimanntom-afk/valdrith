class_name Art
extends RefCounted
## All pixel art is generated at runtime from ASCII sprites and small painters.

const T := 16

const PAL := {
	"k": Color("1a1424"), "w": Color("f4f0e8"), "s": Color("f0c090"), "h": Color("6a3a1a"),
	"g": Color("3a8a3a"), "G": Color("24602a"), "b": Color("7a4a22"), "B": Color("4a2a12"),
	"y": Color("e8c040"), "r": Color("c83030"), "R": Color("801818"), "u": Color("3060c0"),
	"U": Color("1c3878"), "e": Color("9090a0"), "E": Color("5a5a68"), "p": Color("7a3aa0"),
	"P": Color("4a1a68"), "o": Color("e88a20"), "l": Color("78c850"), "c": Color("60d0e8"),
	"n": Color("e8e0c8"), "N": Color("b0a890"), "m": Color("c8d0d8"),
}

const HERO_DOWN := [
	"................",
	"......kkkk......",
	".....khhhhk.....",
	"....khhhhhhk....",
	"....khsssshk....",
	"....kskssksk....",
	"....kssssssk....",
	".....krrrrk.....",
	"....kuurruuk....",
	"...ksuuuuuusk...",
	"...ksuuyyuusk...",
	"....kuuuuuuk....",
	".....kUk.kUk....",
	".....kBk.kBk....",
	"................",
	"................",
]
const HERO_UP := [
	"................",
	"......kkkk......",
	".....khhhhk.....",
	"....khhhhhhk....",
	"....khhhhhhk....",
	"....khhhhhhk....",
	"....kshhhhsk....",
	".....krrrrk.....",
	"....kuuuuuuk....",
	"...ksuuuuuusk...",
	"...ksuuuuuusk...",
	"....kuuuuuuk....",
	".....kUk.kUk....",
	".....kBk.kBk....",
	"................",
	"................",
]
const HERO_SIDE := [
	"................",
	"......kkkk......",
	".....khhhhk.....",
	"....khhhhhhk....",
	"....khhhsssk....",
	"....khhsskskk...",
	".....khsssssk...",
	".....krrrrkk....",
	"....kuuurrk.....",
	"....kuuusk......",
	"....kuuyyk......",
	"....kuuuuk......",
	".....kUkUk......",
	".....kBkBk......",
	"................",
	"................",
]
const SLIME := [
	"................",
	"................",
	"................",
	"................",
	"................",
	"......kkkk......",
	"....kkllllkk....",
	"...kllwlllllk...",
	"..kllwlllllllk..",
	"..kllkllllkllk..",
	"..kllkllllkllk..",
	"..klllllllllllk.",
	"..kGllllllllGk..",
	"...kGGGGGGGGk...",
	"....kkkkkkkk....",
	"................",
]
const WOLF := [
	"................",
	"................",
	"................",
	"................",
	"................",
	"................",
	"..........kk....",
	".........keek...",
	"k......kkeeeEk..",
	"ek...kkeeeekeek.",
	".ekkkeeeeeeeeeek",
	"..keeeeeeeeeEkk.",
	"..kEeeeeeeeEk...",
	"..kEk.kEk.kEk...",
	"..kk..kk..kk....",
	"................",
]
const SKELETON := [
	"................",
	"......kkkk......",
	".....knnnnk.....",
	"....knnnnnnk....",
	"....knkknkknk...",
	"....knnnnnnnk...",
	".....knNnNnk....",
	"......kkkkk.....",
	"....kkNnnnNkk...",
	"...kn.kNnNk.nk..",
	"...kn.knnnk.nk..",
	"...k..kNnNk..k..",
	"......kn.nk.....",
	"......kn.nk.....",
	".....kk...kk....",
	"................",
]
const BAT := [
	"................",
	"................",
	"................",
	"................",
	"................",
	"..k..........k..",
	".kPk...kk...kPk.",
	"kPPPk.kppk.kPPPk",
	"kPPPPkprrpkPPPPk",
	".kPPPkppppkPPPk.",
	"..kk.kkppkk.kk..",
	"......kkkk......",
	"................",
	"................",
	"................",
	"................",
]
const BOSS := [
	"....y.y..y.y....",
	"....yyyyyyyy....",
	"...knnnnnnnnk...",
	"...knkrkkrknk...",
	"...knnnnnnnnk...",
	"....knNnNnNk....",
	"..PPkkkkkkkkPP..",
	".PPPknNnnNnkPPP.",
	".PpPkNnnnnNkPpP.",
	".PpPknNnnNnkPpP.",
	".PpPPkNnnNkPPpP.",
	".PpPPPkkkkPPPpP.",
	".PpPPPPPPPPPPpP.",
	".PPPPPPPPPPPPPP.",
	"..PkPPkPPkPPkP..",
	"................",
]

const WITCH := [
	".......kk.......",
	"......kEEk......",
	".....kEEEk......",
	"....kEEEEEk.....",
	"..kkEyEEEEEkk...",
	".kEEEEEEEEEEEk..",
	"...kNlllllNk....",
	"...kNrlllrNk....",
	"...kNlllllNk....",
	"....kklllkk.....",
	"...kGGkkkGGk....",
	"..klGGGGGGGlk...",
	"..kGGGgGgGGGk...",
	"..kGGGGGGGGGk...",
	"...kGGGGGGGk....",
	"....kkkkkkk.....",
]
const TOAD := [
	"................",
	"................",
	"................",
	"................",
	"................",
	"................",
	"....kk....kk....",
	"...kwkk..kkwk...",
	"...kkgkkkkgkk...",
	"..kggggggggggk..",
	".kgggGggggGgggk.",
	".kggggggggggggk.",
	".kgyyyyyyyyyygk.",
	"kGGkyyyyyyyykGGk",
	"kk.kkkkkkkkkk.kk",
	"................",
]

static var _cache := {}


static func sprite(name: String, overrides := {}) -> ImageTexture:
	var key := name + str(overrides)
	if _cache.has(key):
		return _cache[key]
	var rows: Array = {
		"hero_down": HERO_DOWN, "hero_up": HERO_UP, "hero_side": HERO_SIDE,
		"slime": SLIME, "wolf": WOLF, "skeleton": SKELETON, "bat": BAT, "boss": BOSS,
		"witch": WITCH, "toad": TOAD,
	}[name]
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(mini(rows.size(), T)):
		var row: String = rows[y]
		for x in range(mini(row.length(), T)):
			var ch := row[x]
			if ch == ".":
				continue
			var col: Color = overrides.get(ch, PAL.get(ch, Color.MAGENTA))
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


# ------------------------------------------------------------------ tiles
const TILE_NAMES := [
	"grass0", "grass1", "grass2", "grass3", "herb", "tree", "water0", "water1",
	"path", "sand", "rock", "ore", "logs", "hwall", "roof", "door",
	"bench", "fence", "bridge", "cave", "mountain", "dwall", "dfloor0", "dfloor1",
	"stairs", "chest", "chest_open", "locked", "pillar", "torch0", "torch1", "bones",
	"window", "stump", "moorgrass0", "moorgrass1", "swamp", "deadtree", "reeds", "mushroom",
	"temple", "bog0", "bog1", "trunk", "rock_moor", "snow", "pine", "desert", "cactus", "cobble", "wegstein",
]
const ATLAS_COLS := 8

static var atlas: ImageTexture
static var _canopy: ImageTexture
static var _light: Texture2D


## Large tree crown drawn above characters (32x32).
static func canopy() -> ImageTexture:
	if _canopy:
		return _canopy
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var blobs := [[16, 15, 12, Color("1c4a1e")], [10, 17, 7, Color("1c4a1e")], [22, 17, 7, Color("1c4a1e")],
		[16, 15, 11, Color("2a6428")], [10, 17, 6, Color("2a6428")], [22, 17, 6, Color("2a6428")],
		[14, 12, 8, Color("347a30")], [9, 15, 4, Color("347a30")], [20, 13, 6, Color("347a30")],
		[12, 9, 5, Color("44923a")], [19, 10, 3, Color("44923a")], [11, 8, 2, Color("62ae4c")]]
	for b in blobs:
		var cx: int = b[0]
		var cy: int = b[1]
		var r: int = b[2]
		for y in range(cy - r, cy + r + 1):
			for x in range(cx - r, cx + r + 1):
				if x >= 0 and x < 32 and y >= 0 and y < 32 and (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
					img.set_pixel(x, y, b[3])
	# leaf texture
	for i in 70:
		var x := rng.randi_range(4, 27)
		var y := rng.randi_range(4, 27)
		var c := img.get_pixel(x, y)
		if c.a > 0.5:
			img.set_pixel(x, y, c.darkened(0.18) if i % 2 == 0 else c.lightened(0.12))
	_canopy = ImageTexture.create_from_image(img)
	return _canopy


static func light_tex() -> Texture2D:
	if _light:
		return _light
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 0.45))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_light = t
	return _light
static var tile_index := {}


static func tile_rect(name: String) -> Rect2:
	var i: int = tile_index[name]
	return Rect2((i % ATLAS_COLS) * T, (i / ATLAS_COLS) * T, T, T)


static func build_atlas() -> void:
	if atlas != null:
		return
	var rows := int(ceil(TILE_NAMES.size() / float(ATLAS_COLS)))
	var img := Image.create(ATLAS_COLS * T, rows * T, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in TILE_NAMES.size():
		var n: String = TILE_NAMES[i]
		tile_index[n] = i
		var p := _Painter.new(img, (i % ATLAS_COLS) * T, (i / ATLAS_COLS) * T, i * 977 + 13)
		_paint(p, n)
	atlas = ImageTexture.create_from_image(img)


static func _paint(p: _Painter, n: String) -> void:
	match n:
		"grass0", "grass1", "grass2", "grass3":
			p.grass(int(n.substr(5)))
		"herb":
			p.grass(1)
			for v in [Vector2i(6, 11), Vector2i(7, 10), Vector2i(9, 10), Vector2i(10, 11), Vector2i(8, 12), Vector2i(7, 12), Vector2i(9, 12), Vector2i(8, 11), Vector2i(5, 12), Vector2i(11, 12)]:
				p.px(v.x, v.y, Color("2a6a22"))
			for v in [Vector2i(8, 9), Vector2i(8, 10)]:
				p.px(v.x, v.y, Color("2a6a22"))
			for v in [Vector2i(6, 8), Vector2i(10, 8), Vector2i(8, 7)]:
				p.px(v.x, v.y, Color("60d0e8"))
				p.px(v.x + 1, v.y, Color("60d0e8"))
				p.px(v.x, v.y + 1, Color("3090c8"))
		"tree":
			p.grass(0)
			p.rect(7, 10, 2, 6, Color("6a4020"))
			p.px(6, 15, Color("6a4020")); p.px(9, 15, Color("6a4020"))
			p.circle(8, 7, 7, Color("1e4e1e"))
			p.circle(8, 7, 6, Color("2e6e2a"))
			p.circle(7, 6, 4, Color("3e8e34"))
			p.speckle(Color("5aaa48"), 6, Rect2i(3, 2, 8, 6))
			p.speckle(Color("24582a"), 8, Rect2i(4, 6, 9, 6))
		"water0", "water1":
			var f := int(n.substr(5))
			p.fill(Color("3a70c8"))
			p.speckle(Color("3466b8"), 20, Rect2i(0, 0, 16, 16))
			for yy in [3, 9, 14]:
				var off: int = (yy * 3 + f * 3) % 12
				for xx in range(4):
					p.px((off + xx) % 16, yy, Color("7ab0f0"))
		"path":
			p.fill(Color("c8a870"))
			p.speckle(Color("a88850"), 14, Rect2i(0, 0, 16, 16))
			p.speckle(Color("dcc090"), 10, Rect2i(0, 0, 16, 16))
		"sand":
			p.fill(Color("e0cc90"))
			p.speckle(Color("c8b478"), 12, Rect2i(0, 0, 16, 16))
			p.speckle(Color("f0e0b0"), 8, Rect2i(0, 0, 16, 16))
		"rock", "ore", "rock_moor":
			if n == "rock_moor":
				p.moor(false)
			else:
				p.grass(2)
			p.circle(8, 9, 7, Color("3a3a44"))
			p.circle(8, 9, 6, Color("7a7a86"))
			p.circle(9, 10, 4, Color("6a6a74"))
			p.circle(6, 7, 3, Color("9a9aa6"))
			p.px(5, 5, Color("b8b8c4")); p.px(6, 5, Color("b8b8c4"))
			if n == "ore":
				for v in [Vector2i(5, 9), Vector2i(9, 6), Vector2i(10, 11), Vector2i(7, 12), Vector2i(12, 8), Vector2i(6, 11)]:
					p.px(v.x, v.y, Color("f0c040"))
					p.px(v.x + 1, v.y, Color("e88a20"))
		"logs":
			p.grass(3)
			for i in range(3):
				var yy := 12 - i * 4
				var x0 := 2 + (i % 2) * 2
				p.rect(x0, yy - 2, 11, 4, Color("8a5a2a"))
				p.rect(x0, yy - 2, 11, 1, Color("a87440"))
				p.rect(x0, yy + 1, 11, 1, Color("5a3414"))
				p.rect(x0 + 10, yy - 2, 2, 4, Color("d0a868"))
				p.px(x0 + 10, yy - 1, Color("8a5a2a"))
		"hwall", "window", "door":
			p.fill(Color("d8b080"))
			for yy in [3, 7, 11, 15]:
				p.rect(0, yy, 16, 1, Color("a88050"))
			for yy in range(0, 16, 4):
				p.px((yy * 5) % 16, yy + 1, Color("a88050"))
				p.px((yy * 5 + 8) % 16, yy + 2, Color("a88050"))
			if n == "window":
				p.rect(4, 4, 8, 7, Color("4a2a12"))
				p.rect(5, 5, 6, 5, Color("6a90c0"))
				p.rect(7, 5, 2, 5, Color("4a2a12"))
				p.rect(5, 7, 6, 1, Color("4a2a12"))
				p.px(5, 5, Color("a8c8f0"))
			elif n == "door":
				p.rect(3, 2, 10, 14, Color("4a2a12"))
				p.rect(4, 3, 8, 13, Color("7a4a22"))
				p.rect(7, 3, 1, 13, Color("5a3418"))
				p.px(10, 9, Color("e8c040"))
		"roof":
			p.fill(Color("b83a2a"))
			for yy in range(0, 16, 4):
				p.rect(0, yy + 3, 16, 1, Color("7a2216"))
				for xx in range(0, 16, 4):
					p.px((xx + (yy / 4 % 2) * 2) % 16, yy + 1, Color("8a2a1e"))
					p.px((xx + (yy / 4 % 2) * 2) % 16, yy + 2, Color("8a2a1e"))
				p.rect(0, yy, 16, 1, Color("d05a40"))
		"bench":
			p.fill(Color("c8a870"))
			p.speckle(Color("a88850"), 8, Rect2i(0, 0, 16, 16))
			p.rect(2, 11, 2, 4, Color("4a2a12"))
			p.rect(12, 11, 2, 4, Color("4a2a12"))
			p.rect(1, 5, 14, 6, Color("4a2a12"))
			p.rect(1, 5, 14, 5, Color("9a6a32"))
			p.rect(1, 5, 14, 1, Color("c08a4a"))
			p.rect(4, 3, 1, 5, Color("6a4020"))
			p.rect(3, 2, 3, 2, Color("8a8a96"))
			p.rect(9, 6, 4, 2, Color("b8b8c4"))
		"fence":
			p.grass(0)
			for xx in [2, 12]:
				p.rect(xx, 4, 2, 11, Color("6a4020"))
				p.rect(xx, 4, 1, 11, Color("9a6a3a"))
			p.rect(0, 6, 16, 2, Color("8a5a2a"))
			p.rect(0, 11, 16, 2, Color("8a5a2a"))
			p.rect(0, 6, 16, 1, Color("b08048"))
			p.rect(0, 11, 16, 1, Color("b08048"))
		"bridge":
			p.fill(Color("3a70c8"))
			p.rect(0, 1, 16, 14, Color("4a2a12"))
			for xx in range(0, 16, 4):
				p.rect(xx, 1, 3, 14, Color("a07040"))
				p.rect(xx, 1, 1, 14, Color("c09060"))
			p.rect(0, 0, 16, 1, Color("5a3418"))
			p.rect(0, 15, 16, 1, Color("5a3418"))
		"cave":
			p.mountain()
			p.circle(8, 12, 6, Color("2a1e18"))
			p.circle(8, 12, 5, Color("100810"))
			p.rect(3, 12, 10, 4, Color("100810"))
		"mountain":
			p.mountain()
		"dwall":
			p.dwall()
		"dfloor0", "dfloor1":
			p.dfloor(n == "dfloor1")
		"stairs":
			p.dfloor(false)
			for i in range(5):
				var c := Color("9a94a4").darkened(i * 0.15)
				p.rect(2, 2 + i * 3, 12, 3, c)
				p.rect(2, 2 + i * 3, 12, 1, c.lightened(0.2))
			p.rect(1, 1, 1, 15, Color("1a1424"))
			p.rect(14, 1, 1, 15, Color("1a1424"))
		"chest", "chest_open":
			p.dfloor(false)
			p.rect(2, 5, 12, 10, Color("1a1424"))
			p.rect(3, 6, 10, 8, Color("b06a2a"))
			if n == "chest":
				p.rect(3, 6, 10, 3, Color("8a4a1a"))
				p.rect(3, 9, 10, 1, Color("1a1424"))
				p.rect(7, 8, 2, 3, Color("e8c040"))
			else:
				p.rect(3, 6, 10, 4, Color("2a1408"))
				p.rect(2, 3, 12, 3, Color("8a4a1a"))
				p.px(6, 7, Color("e8c040")); p.px(9, 8, Color("e8c040"))
			p.rect(3, 13, 10, 1, Color("6a3a14"))
		"locked":
			p.dwall()
			p.rect(2, 1, 12, 15, Color("1a1424"))
			p.rect(3, 2, 10, 14, Color("6a4a2a"))
			for yy in [4, 9, 13]:
				p.rect(3, yy, 10, 1, Color("8a8a96"))
			p.rect(7, 7, 2, 4, Color("e8c040"))
			p.px(7, 8, Color("1a1424")); p.px(8, 8, Color("1a1424"))
			p.px(7, 9, Color("1a1424"))
		"pillar":
			p.dfloor(false)
			p.rect(3, 1, 10, 15, Color("1a1424"))
			p.rect(4, 2, 8, 13, Color("8a8494"))
			p.rect(4, 2, 2, 13, Color("aaa4b4"))
			p.rect(10, 2, 2, 13, Color("6a6474"))
			p.rect(3, 1, 10, 2, Color("aaa4b4"))
			p.rect(3, 13, 10, 3, Color("6a6474"))
		"torch0", "torch1":
			p.dwall()
			p.rect(7, 8, 2, 6, Color("6a4020"))
			var f := n == "torch1"
			p.circle(8, 6, 3 if not f else 2, Color("e88a20"))
			p.circle(8, 6 if not f else 7, 2 if not f else 1, Color("f8e060"))
			p.px(8, 2 if not f else 3, Color("e88a20"))
		"bones":
			p.dfloor(true)
			for v in [Vector2i(4, 9), Vector2i(5, 9), Vector2i(6, 10), Vector2i(7, 10), Vector2i(10, 5), Vector2i(10, 6), Vector2i(11, 7), Vector2i(9, 12), Vector2i(10, 12)]:
				p.px(v.x, v.y, Color("d8d0b8"))
		"moorgrass0", "moorgrass1":
			p.moor(n == "moorgrass1")
		"swamp":
			p.fill(Color("4a5e3a"))
			p.circle(5, 5, 4, Color("3e5a50"))
			p.circle(11, 10, 5, Color("3e5a50"))
			p.circle(4, 12, 3, Color("3e5a50"))
			p.speckle(Color("6a8a5a"), 10, Rect2i(0, 0, 16, 16))
			p.rect(9, 9, 3, 1, Color("7aa08a")); p.rect(3, 4, 3, 1, Color("7aa08a"))
		"deadtree":
			p.moor(false)
			p.rect(7, 5, 2, 11, Color("3a2a1e"))
			p.rect(6, 14, 4, 2, Color("3a2a1e"))
			for v in [Vector2i(5, 4), Vector2i(4, 3), Vector2i(3, 2), Vector2i(9, 6), Vector2i(10, 5), Vector2i(11, 4), Vector2i(12, 4), Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(6, 5), Vector2i(7, 1)]:
				p.px(v.x, v.y, Color("3a2a1e"))
			p.px(7, 6, Color("5a4630")); p.px(7, 9, Color("5a4630"))
		"reeds":
			p.moor(true)
			for xx in [3, 6, 8, 11, 13]:
				var top: int = 3 + (xx * 7) % 5
				p.rect(xx, top, 1, 15 - top, Color("7a8a3a"))
				p.rect(xx, top, 1, 2, Color("6a3a1a"))
		"mushroom":
			p.moor(false)
			for v in [Vector2i(5, 10), Vector2i(10, 8), Vector2i(8, 12)]:
				p.rect(v.x, v.y + 1, 1, 3, Color("e8e0c8"))
				p.rect(v.x - 2, v.y - 1, 5, 2, Color("a03ad0"))
				p.rect(v.x - 1, v.y - 2, 3, 1, Color("a03ad0"))
				p.px(v.x - 1, v.y - 1, Color("f4f0e8"))
				p.px(v.x + 1, v.y, Color("f4f0e8"))
		"temple":
			p.fill(Color("5a6a5a"))
			p.speckle(Color("4a7a3a"), 20, Rect2i(0, 0, 16, 16))
			p.rect(2, 2, 12, 14, Color("1a1424"))
			p.rect(3, 3, 10, 13, Color("0a0810"))
			for i in 3:
				p.rect(4, 8 + i * 3, 8, 1, Color("3a3a44").lightened(i * 0.1))
			p.rect(2, 1, 12, 2, Color("7a8a7a"))
			p.px(5, 2, Color("6aaa4a")); p.px(10, 1, Color("6aaa4a"))
		"bog0", "bog1":
			p.fill(Color("2a4a3a"))
			p.speckle(Color("24403a"), 20, Rect2i(0, 0, 16, 16))
			var f2 := 0 if n == "bog0" else 1
			for yy in [4, 11]:
				var off2: int = (yy * 5 + f2 * 3) % 12
				for xx in range(3):
					p.px((off2 + xx) % 16, yy, Color("4a7a5a"))
			p.px(6 + f2 * 3, 8, Color("6a9a6a"))
		"trunk":
			p.grass(0)
			p.circle(8, 13, 5, Color("3c7a30"))
			p.circle(9, 13, 4, Color("336a2a"))
			p.rect(6, 7, 4, 8, Color("5a3618"))
			p.rect(6, 7, 1, 8, Color("7a4e28"))
			p.rect(9, 7, 1, 8, Color("3e2410"))
			p.px(5, 14, Color("5a3618")); p.px(10, 14, Color("5a3618"))
		"snow", "pine":
			p.fill(Color("e4e8f0"))
			p.speckle(Color("cdd4e2"), 16, Rect2i(0, 0, 16, 16))
			p.speckle(Color("ffffff"), 8, Rect2i(0, 0, 16, 16))
			if n == "pine":
				p.circle(8, 13, 4, Color("b8c0d4"))
				p.rect(7, 8, 2, 7, Color("4a3018"))
		"desert", "cactus":
			p.fill(Color("e2c482"))
			p.speckle(Color("c8a868"), 14, Rect2i(0, 0, 16, 16))
			p.speckle(Color("f0d898"), 8, Rect2i(0, 0, 16, 16))
			if n == "cactus":
				p.rect(7, 3, 3, 12, Color("3a7a3a"))
				p.rect(4, 6, 2, 4, Color("3a7a3a"))
				p.rect(4, 9, 3, 1, Color("3a7a3a"))
				p.rect(11, 5, 2, 4, Color("3a7a3a"))
				p.rect(10, 8, 2, 1, Color("3a7a3a"))
				p.rect(8, 3, 1, 12, Color("5a9a4a"))
		"cobble":
			p.fill(Color("8a8490"))
			for yy in range(0, 16, 4):
				for xx in range(0, 16, 5):
					p.rect((xx + (yy / 4 % 2) * 2) % 16, yy, 4, 3, Color("a29cab"))
		"wegstein":
			p.fill(Color("8a8490"))
			p.rect(4, 1, 8, 15, Color("1a1424"))
			p.rect(5, 2, 6, 13, Color("5a5a6a"))
			p.rect(5, 2, 2, 13, Color("7a7a8a"))
			p.rect(7, 5, 2, 6, Color("60d0e8"))
			p.px(6, 7, Color("a0f0ff")); p.px(9, 8, Color("a0f0ff"))
		"stump":
			p.grass(2)
			p.circle(8, 10, 4, Color("4a2a12"))
			p.circle(8, 10, 3, Color("c09a60"))
			p.px(8, 10, Color("8a6a3a"))


class _Painter:
	var img: Image
	var ox: int
	var oy: int
	var rng := RandomNumberGenerator.new()

	func _init(i: Image, x: int, y: int, seed_v: int) -> void:
		img = i
		ox = x
		oy = y
		rng.seed = seed_v

	func px(x: int, y: int, c: Color) -> void:
		if x >= 0 and x < 16 and y >= 0 and y < 16:
			img.set_pixel(ox + x, oy + y, c)

	func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
		for yy in range(y, y + h):
			for xx in range(x, x + w):
				px(xx, yy, c)

	func fill(c: Color) -> void:
		rect(0, 0, 16, 16, c)

	func circle(cx: int, cy: int, r: int, c: Color) -> void:
		for yy in range(cy - r, cy + r + 1):
			for xx in range(cx - r, cx + r + 1):
				if (xx - cx) * (xx - cx) + (yy - cy) * (yy - cy) <= r * r + r / 2:
					px(xx, yy, c)

	func speckle(c: Color, n: int, area: Rect2i) -> void:
		for i in n:
			px(area.position.x + rng.randi() % area.size.x, area.position.y + rng.randi() % area.size.y, c)

	func grass(v: int) -> void:
		var r2 := RandomNumberGenerator.new()
		r2.seed = 1000 + v
		var saved := rng
		rng = r2
		fill(Color("4a9a3c"))
		speckle(Color("3c8a30"), 16, Rect2i(0, 0, 16, 16))
		speckle(Color("5cae4a"), 12, Rect2i(0, 0, 16, 16))
		if v == 3:
			for i in 3:
				var x := rng.randi() % 14 + 1
				var y := rng.randi() % 14 + 1
				px(x, y, Color("f4f0e8") if i % 2 == 0 else Color("f0d050"))
		rng = saved

	func moor(alt: bool) -> void:
		fill(Color("4a6a3a"))
		speckle(Color("3c5a30"), 16, Rect2i(0, 0, 16, 16))
		speckle(Color("5a7a44"), 10, Rect2i(0, 0, 16, 16))
		if alt:
			speckle(Color("6a5a3a"), 6, Rect2i(0, 0, 16, 16))

	func mountain() -> void:
		fill(Color("7a6a5a"))
		speckle(Color("8e7e6c"), 18, Rect2i(0, 0, 16, 16))
		speckle(Color("5a4a3a"), 14, Rect2i(0, 0, 16, 16))
		for i in 5:
			px(3 + i, 4 + i / 2, Color("4a3a2e"))
			px(10 + i / 2, 9 + i, Color("4a3a2e"))

	func dwall() -> void:
		fill(Color("2a2436"))
		for row in range(4):
			var y := row * 4
			var off := (row % 2) * 4
			for bx in range(-1, 3):
				rect(bx * 8 + off + 1, y + 1, 7, 3, Color("3e3850"))
				rect(bx * 8 + off + 1, y + 1, 7, 1, Color("4e4862"))

	func dfloor(alt: bool) -> void:
		fill(Color("4a4452"))
		rect(0, 7, 16, 1, Color("3a3442"))
		rect(7 if not alt else 3, 0, 1, 7, Color("3a3442"))
		rect(11 if not alt else 12, 8, 1, 8, Color("3a3442"))
		speckle(Color("544e5e"), 10, Rect2i(0, 0, 16, 16))
		speckle(Color("403a48"), 8, Rect2i(0, 0, 16, 16))
