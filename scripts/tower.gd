class_name RiftTower
## The Endless Rift: random floors, deterministic per (floor, seed) so co-op partners see the same map.

const W := 46
const H := 34
const FAMILIES := [["wolf", ""], ["skeleton", ""], ["spider", ""], ["golem", ""], ["scorpion", ""], ["bear", ""],
	["shade", ""], ["bat", ""], ["toad", ""], ["wisp", ""], ["skeleton", "riss"], ["wolf", "schatten"], ["golem", "riss"],
	["spider", "frost"], ["scorpion", "sand"], ["shade", "schatten"], ["bear", "kult"], ["skeleton", "kult"]]


static func map_name(floor_n: int, seed_v: int) -> String:
	return "riss-%d-%d" % [floor_n, seed_v]


static func parse(n: String) -> Array:
	var p := n.split("-")
	return [int(p[1]), int(p[2])]


static func is_boss_floor(floor_n: int) -> bool:
	return floor_n % 5 == 0


## Monster mix of a floor (3 families, deeper floors use rift/shadow variants more often).
static func enemies(floor_n: int, seed_v: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_v, floor_n, "mix"])
	var out := []
	var pool: int = mini(FAMILIES.size(), 10 + floor_n)
	for i in 3:
		var f: Array = FAMILIES[rng.randi_range(0, pool - 1)]
		out.append(f[0] + (":" + f[1] if f[1] != "" else ""))
	return out


static func gen(floor_n: int, seed_v: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_v, floor_n])
	var g := []
	for y in H:
		var row := []
		row.resize(W)
		row.fill("#")
		g.append(row)
	var rooms := []
	var tries := 0
	var want := 6 + mini(floor_n / 4, 4)
	while rooms.size() < want and tries < 400:
		tries += 1
		var rw := rng.randi_range(6, 11)
		var rh := rng.randi_range(5, 8)
		var rx := rng.randi_range(2, W - rw - 3)
		var ry := rng.randi_range(2, H - rh - 3)
		var ok := true
		for r in rooms:
			if rx < r[0] + r[2] + 2 and rx + rw + 2 > r[0] and ry < r[1] + r[3] + 2 and ry + rh + 2 > r[1]:
				ok = false
				break
		if not ok:
			continue
		rooms.append([rx, ry, rw, rh])
		for y in range(ry, ry + rh):
			for x in range(rx, rx + rw):
				g[y][x] = "_"
	# corridors in order (rooms sorted left to right make a winding path)
	rooms.sort_custom(func(a, b): return a[0] < b[0])
	for i in range(1, rooms.size()):
		var a: Array = rooms[i - 1]
		var b: Array = rooms[i]
		var ax: int = a[0] + a[2] / 2
		var ay: int = a[1] + a[3] / 2
		var bx: int = b[0] + b[2] / 2
		var by: int = b[1] + b[3] / 2
		var x := ax
		while x != bx:
			g[ay][x] = "_"
			g[ay + 1][x] = "_"
			x += signi(bx - x)
		var y := ay
		while y != by:
			g[y][bx] = "_"
			g[y][bx + 1] = "_"
			y += signi(by - y)
	# start: up stairs in the first room, exit portal in the last
	var s: Array = rooms[0]
	var sx: int = s[0] + s[2] / 2
	var sy: int = s[1] + s[3] - 1
	g[sy][sx] = "U"
	g[sy - 1][sx] = "@"
	var e: Array = rooms[rooms.size() - 1]
	var ex: int = e[0] + e[2] / 2
	var ey: int = e[1] + e[3] / 2
	g[ey][ex] = ">"
	# torches on walls above rooms
	for r in rooms:
		var tx: int = r[0] + 1 + rng.randi_range(0, maxi(0, r[2] - 3))
		if g[r[1] - 1][tx] == "#":
			g[r[1] - 1][tx] = "t"
	# monsters, elites, chest, boss
	for i in range(1, rooms.size()):
		var r: Array = rooms[i]
		var n := rng.randi_range(2, 3) + mini(floor_n / 6, 3)
		for j in n:
			var px: int = r[0] + rng.randi_range(0, r[2] - 1)
			var py: int = r[1] + rng.randi_range(0, r[3] - 1)
			if g[py][px] == "_":
				g[py][px] = "A" if rng.randf() < 0.06 + floor_n * 0.008 else "r"
		if rng.randf() < 0.5:
			var cx: int = r[0] + rng.randi_range(0, r[2] - 1)
			var cy: int = r[1]
			if g[cy][cx] == "_":
				g[cy][cx] = "c"
		if rng.randf() < 0.3:
			var bx2: int = r[0] + rng.randi_range(0, r[2] - 1)
			var by2: int = r[1] + rng.randi_range(0, r[3] - 1)
			if g[by2][bx2] == "_":
				g[by2][bx2] = "g"
	if is_boss_floor(floor_n):
		g[ey - 2][ex] = "B"
	var lines := []
	for row in g:
		lines.append("".join(row))
	return "\n".join(lines)
