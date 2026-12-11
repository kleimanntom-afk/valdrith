class_name World
extends Node2D
## Tile map storage, rendering and collision.

const T := 16
const SOLID := "TR~oxHrDWFM#cOLPtIKdq"
const MARKERS := "@ewkvB1234fi"

var w := 0
var h := 0
var grid: Array = []  # Array of Array[String]
var base := "."
var view_rect := Rect2()
var anim_t := 0.0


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
		"T": return "tree"
		"~": return "water0" if int(anim_t * 2.0 + (x + y) * 0.25) % 2 == 0 else "water1"
		"=": return "path"
		"s": return "sand"
		"R": return "rock"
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
			draw_texture_rect_region(Art.atlas, Rect2(x * T, y * T, T, T), Art.tile_rect(_tile_name(c, x, y)))
