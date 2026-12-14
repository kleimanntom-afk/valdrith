class_name Sea
## Seafaring: "Das Splittermeer", an ocean map reached from the harbor of Sandhafen.

const NAME := "meer"
const W := 150
const H := 110
const BOAT_PRICE := 1500
const ENEMIES := ["pirate", "pirate", "pirate", "scorpion:sand", "golem"]
## [center, radius, kind, name]
const ISLANDS := [
	[Vector2i(14, 94), 7, "harbor", "Hafeninsel"],
	[Vector2i(46, 68), 9, "pirates", "Piratenbucht"],
	[Vector2i(80, 22), 8, "treasure", "Schatzinsel"],
	[Vector2i(112, 78), 7, "wild", "Nebelinsel"],
	[Vector2i(128, 34), 10, "fort", "Salzherz-Feste"],
	[Vector2i(30, 30), 5, "wild", "Möwenfels"],
	[Vector2i(78, 92), 5, "wild", "Krabbenriff"],
]
const HARBOR := Vector2i(16, 91)       # land tile at the pier (back to Sandhafen)
const BOAT_START := Vector2i(24, 90)   # water tile at the end of the pier
const LAIR := Vector2i(118, 100)       # the sea monster rises here
const CAPTAIN_TILE := Vector2i(128, 34)
const CAPTAIN := "Kapitän Drakkon Salzherz"
const SHIPS := [Vector2i(40, 86), Vector2i(64, 50), Vector2i(96, 30), Vector2i(100, 64), Vector2i(132, 60),
	Vector2i(60, 12), Vector2i(140, 14), Vector2i(92, 100)]
const BOSS_NAME := "Nhyra, die Tiefenmutter"


static func gen() -> String:
	var g := []
	for y in H:
		var row := []
		row.resize(W)
		row.fill("~")
		g.append(row)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7719
	for isl in ISLANDS:
		var c: Vector2i = isl[0]
		var r: int = isl[1]
		for y in range(c.y - r - 2, c.y + r + 3):
			for x in range(c.x - r - 2, c.x + r + 3):
				if x < 1 or y < 1 or x >= W - 1 or y >= H - 1:
					continue
				var wob := sin(x * 0.7 + c.y) * 0.9 + cos(y * 0.6 + c.x) * 0.9
				var d := Vector2(x - c.x, (y - c.y) * 1.1).length() + wob
				if d < r - 1.5:
					g[y][x] = "."
				elif d < r:
					g[y][x] = "s"
		# decoration
		var kind: String = isl[2]
		for i in r * 3:
			var p := c + Vector2i(rng.randi_range(-r + 2, r - 2), rng.randi_range(-r + 2, r - 2))
			if g[p.y][p.x] != ".":
				continue
			var roll := rng.randf()
			if roll < 0.45:
				g[p.y][p.x] = "T"
			elif roll < 0.6:
				g[p.y][p.x] = "o"
			elif roll < 0.75 and kind != "harbor":
				g[p.y][p.x] = "h"
		# monsters and loot
		match kind:
			"pirates", "fort":
				for i in (6 if kind == "pirates" else 8):
					var p2 := c + Vector2i(rng.randi_range(-r + 2, r - 2), rng.randi_range(-r + 2, r - 2))
					if g[p2.y][p2.x] in [".", "s"]:
						g[p2.y][p2.x] = "A" if i == 0 else "r"
				g[c.y - 2][c.x + 1] = "c"
				g[c.y][c.x - 1] = "!"
			"treasure":
				for p3 in [c + Vector2i(-2, -2), c + Vector2i(3, 0), c + Vector2i(-1, 3), c]:
					g[p3.y][p3.x] = "c"
				for i in 4:
					var p4 := c + Vector2i(rng.randi_range(-r + 2, r - 2), rng.randi_range(-r + 2, r - 2))
					if g[p4.y][p4.x] in [".", "s"]:
						g[p4.y][p4.x] = "A" if i == 0 else "r"
			"wild":
				for i in 3:
					var p5 := c + Vector2i(rng.randi_range(-r + 2, r - 2), rng.randi_range(-r + 2, r - 2))
					if g[p5.y][p5.x] in [".", "s"]:
						g[p5.y][p5.x] = "r"
				g[c.y][c.x] = "c"
	# harbor: clear land around the pier, pier of planks out to the boat, campfire
	for y in range(HARBOR.y - 1, HARBOR.y + 2):
		for x in range(HARBOR.x - 2, HARBOR.x + 2):
			g[y][x] = "."
	for x in range(HARBOR.x + 1, BOAT_START.x):
		g[HARBOR.y][x] = "b"
		g[HARBOR.y - 1][x] = "~" if x > HARBOR.x + 3 else g[HARBOR.y - 1][x]
	g[HARBOR.y][HARBOR.x] = "@"
	g[HARBOR.y + 2][HARBOR.x - 2] = "!"
	# fort: the captain's spot stays free
	g[CAPTAIN_TILE.y][CAPTAIN_TILE.x] = "."
	var lines := []
	for row in g:
		lines.append("".join(row))
	return "\n".join(lines)


static func has_boat() -> bool:
	return int(Game.inv.get("boot", 0)) > 0


static func captain_down() -> bool:
	return Game.flags.get("sea_captain", false)


static func boss_down() -> bool:
	return Game.flags.get("boss_see_dead", false)
