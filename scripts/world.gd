class_name World
extends Node2D
## Tile map storage, rendering and collision.

const T := 16
const SOLID := "TR~oxHrDWFM#cOLPtIKdq"
const MARKERS := "@ewkvB12345fi"

var w := 0
var h := 0
var grid: Array = []  # Array of Array[String]
var base := "."
var view_rect := Rect2()
var anim_t := 0.0
var noise := FastNoiseLite.new()
var canopy_layer: Node2D


func _ready() -> void:
	noise.frequency = 0.08
	noise.seed = 4


func load_text(text: String, base_char: String) -> Array:
	## Returns list of markers: [{c, x, y}]
	base = base_char
	grid.clear()
	var markers := []
	var lines := text.strip_edges().split("\n")
	h = lines.size()
	w = 0
	for line in lines:
		w = maxi(w, line.length())
	for y in h:
		var row: Array = []
		var line: String = lines[y]
		for x in w:
			var c: String = line[x] if x < line.length() else "#"
			if MARKERS.contains(c):
				markers.append({"c": c, "x": x, "y": y})
				c = base
			row.append(c)
		grid.append(row)
	return markers


func get_c(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= w or y >= h:
		return "#"
	return grid[y][x]


func set_c(x: int, y: int, c: String) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		grid[y][x] = c


func tile_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))


func is_solid(x: int, y: int) -> bool:
	var c := get_c(x, y)
	if c == "%":
		return not Game.flags.get("moorstiefel", false)
	return SOLID.contains(c)


func blocked(p: Vector2, r: float) -> bool:
	for pt in [p + Vector2(-r, -r * 0.6), p + Vector2(r, -r * 0.6), p + Vector2(-r, r), p + Vector2(r, r)]:
		var t := tile_at(pt)
		if is_solid(t.x, t.y):
			return true
	return false


func pixel_size() -> Vector2:
	return Vector2(w * T, h * T)


func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()


func _tile_name(c: String, x: int, y: int) -> String:
	var hsh := (x * 73856093) ^ (y * 19349663)
	match c:
		".":
			var v := absi(hsh) % 10
			return "grass3" if v == 0 else ("grass1" if v < 4 else ("grass2" if v < 6 else "grass0"))
		"h": return "herb"
		"T": return "trunk"
		"~": return "water0" if int(anim_t * 2.0 + (x + y) * 0.25) % 2 == 0 else "water1"
		"=": return "path"
		"s": return "sand"
		"R": return "rock_moor" if base == "," else "rock"
		"o": return "ore"
		"x": return "logs"
		"X": return "stump"
		"H": return "hwall"
		"I": return "window"
		"r": return "roof"
		"D": return "door"
		"W": return "bench"
		"F": return "fence"
		"b": return "bridge"
		"C": return "cave"
		"M": return "mountain"
		"#": return "dwall"
		"_": return "dfloor1" if absi(hsh) % 3 == 0 else "dfloor0"
		"U": return "stairs"
		"c", "K": return "chest"
		"O": return "chest_open"
		"L": return "locked"
		"P": return "pillar"
		"t": return "torch0" if int(anim_t * 5.0 + x) % 2 == 0 else "torch1"
		"g": return "bones"
		",": return "moorgrass1" if absi(hsh) % 5 == 0 else "moorgrass0"
		"%": return "swamp"
		"d": return "deadtree"
		"j": return "reeds"
		"m": return "mushroom"
		"Q": return "temple"
		"q": return "bog0" if int(anim_t * 1.5 + (x + y) * 0.3) % 2 == 0 else "bog1"
		"Z", "Y": return "path"
	return "grass0"


func _draw() -> void:
	var x0 := maxi(0, floori(view_rect.position.x / T) - 1)
	var y0 := maxi(0, floori(view_rect.position.y / T) - 1)
	var x1 := mini(w - 1, ceili(view_rect.end.x / T) + 1)
	var y1 := mini(h - 1, ceili(view_rect.end.y / T) + 1)
	for y in range(y0, y1 + 1):
		var row: Array = grid[y]
		for x in range(x0, x1 + 1):
			var c: String = row[x]
			var mod := Color.WHITE
			if c == "." or c == "," or c == "T" or c == "h" or c == "x" or c == "F":
				var nv := noise.get_noise_2d(x, y)
				mod = Color(1.0 + nv * 0.12, 1.0 + nv * 0.08, 1.0 - nv * 0.06)
			draw_texture_rect_region(Art.atlas, Rect2(x * T, y * T, T, T), Art.tile_rect(_tile_name(c, x, y)), mod)


## Draws tree crowns above characters for a sense of depth.
class CanopyLayer:
	extends Node2D
	var world: World
	var player_pos := Vector2.ZERO
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var vr := world.view_rect
		var x0 := maxi(0, floori(vr.position.x / 16) - 2)
		var y0 := maxi(0, floori(vr.position.y / 16) - 1)
		var x1 := mini(world.w - 1, ceili(vr.end.x / 16) + 2)
		var y1 := mini(world.h - 1, ceili(vr.end.y / 16) + 3)
		var tex := Art.canopy()
		for y in range(y0, y1 + 1):
			var row: Array = world.grid[y]
			for x in range(x0, x1 + 1):
				if row[x] != "T":
					continue
				var sway := sin(t * 1.3 + x * 0.7 + y * 0.4) * 0.8
				var pos := Vector2(x * 16 - 8 + sway, y * 16 - 21)
				var near := Rect2(pos + Vector2(4, 2), Vector2(24, 26)).has_point(player_pos + Vector2(0, -6))
				var nv := world.noise.get_noise_2d(x, y)
				draw_texture(tex, pos, Color(1.0 + nv * 0.15, 1.0 + nv * 0.1, 1.0 - nv * 0.05, 0.45 if near else 1.0))
