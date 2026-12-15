class_name SafeZone
## v2.2: towns are safe. Monsters cannot enter a town's fence, the hero takes
## no damage inside, and guards at each gate strike monsters that come close.

const GUARD_RANGE := 72.0
const GUARD_CD := 0.7

static var mask := PackedByteArray()
static var mw := 0


static func build(main: Node) -> void:
	var w: int = main.world.w
	var h: int = main.world.h
	mw = w
	mask = PackedByteArray()
	mask.resize(w * h)
	for town in main.wdata["towns"]:
		var x0 := int(town["x"])
		var y0 := int(town["y"])
		for y in range(y0, y0 + int(town["h"])):
			for x in range(x0, x0 + int(town["w"])):
				if x >= 0 and y >= 0 and x < w and y < h:
					mask[y * w + x] = 1


static func safe_tile(main: Node, t: Vector2i) -> bool:
	if main.map_name != "world" or mask.is_empty() or t.x < 0 or t.y < 0 or t.x >= mw:
		return false
	var i := t.y * mw + t.x
	return i < mask.size() and mask[i] == 1


static func safe_at(main: Node, p: Vector2) -> bool:
	return safe_tile(main, Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)))


## Gates = openings in the fence ring of each town; two guards stand just outside each.
static func gate_spots(main: Node) -> Array:
	var out: Array = []
	var wd: World = main.world
	for town in main.wdata["towns"]:
		var x0 := int(town["x"])
		var y0 := int(town["y"])
		var x1 := x0 + int(town["w"]) - 1
		var y1 := y0 + int(town["h"]) - 1
		var sides := [
			[Vector2i(x0, y0), Vector2i(1, 0), x1 - x0 + 1, Vector2i(0, -1)],
			[Vector2i(x0, y1), Vector2i(1, 0), x1 - x0 + 1, Vector2i(0, 1)],
			[Vector2i(x0, y0), Vector2i(0, 1), y1 - y0 + 1, Vector2i(-1, 0)],
			[Vector2i(x1, y0), Vector2i(0, 1), y1 - y0 + 1, Vector2i(1, 0)],
		]
		for s in sides:
			var st: Vector2i = s[0]
			var dv: Vector2i = s[1]
			var n: int = s[2]
			var outv: Vector2i = s[3]
			var run: Array = []
			for i in n + 1:
				var t := st + dv * i
				var open: bool = i < n and wd.get_c(t.x, t.y) != "F" and not main._solid_tile(t)
				if open:
					run.append(t)
				elif not run.is_empty():
					if run.size() <= 5:
						var a: Vector2i = run[0] - dv
						var b: Vector2i = run[run.size() - 1] + dv
						for g in [a, b]:
							var gt: Vector2i = g + outv
							if main._solid_tile(gt):
								gt = g - outv
							out.append({"tile": gt, "face": Vector2(outv), "town": str(town["name"])})
					run.clear()
	return out


static func spawn_guards(main: Node) -> void:
	var names := ["Wache Bren", "Wache Ottmar", "Wache Ilse", "Wache Garrick", "Wache Svea", "Wache Konrad", "Wache Mira", "Wache Lothar"]
	var i := 0
	for g in gate_spots(main):
		var t: Vector2i = g["tile"]
		var npc := Npc.new()
		npc.main = main
		npc.setup_special("wache", names[(i + hash(str(g["town"]))) % names.size()])
		npc.position = Vector2((t.x + 0.5) * 16.0, (t.y + 0.5) * 16.0)
		npc.home = npc.position
		npc.seed_i = i
		npc.quest = {}
		main.entities.add_child(npc)
		main.npcs.append(npc)
		i += 1


## Guard tick (host or solo): strike the nearest monster in range.
static func guard_tick(npc: Node, delta: float) -> void:
	npc.hurt_cd -= delta
	if npc.hurt_cd > 0.0 or Net.client():
		return
	npc.hurt_cd = 0.25
	if npc.position.distance_squared_to(npc.main.player.position) > 640.0 * 640.0:
		npc.hurt_cd = 1.0
		return
	var best: Node2D = null
	var bd := GUARD_RANGE
	for e in npc.main.entities.get_children():
		if not (e is Enemy) or e is Companion or e.is_queued_for_deletion():
			continue
		if e.get("mirror"):
			continue
		var d: float = e.position.distance_to(npc.position)
		if d < bd:
			bd = d
			best = e
	if best == null:
		npc.flip = false
		return
	npc.hurt_cd = GUARD_CD
	npc.flip = best.position.x < npc.position.x
	var dmg := maxf(30.0, float(best.get("max_hp")) * 0.4)
	best.take_hit(dmg, (best.position - npc.position).normalized() * 160.0)
	npc.main.fx.burst(best.position, Color("e8e0c0"), 6)
	Game.play_sfx("hit")
