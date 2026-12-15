class_name Farm
## v2.2: your own farmstead behind the house door in Hollerbrunn.
## Fields are bought one by one; crops need tilling, seed and water each day and only
## grow in their season (the greenhouse ignores seasons). Barn and coop hold animals.

const NAME := "hof"
const W := 48
const H := 30
const SEASON_DAYS := 7
const SEASONS := ["Frühling", "Sommer", "Herbst", "Winter"]
## field plots (inner rects); plot 0 comes with the farm
const PLOTS := [Rect2i(6, 14, 7, 4), Rect2i(18, 14, 7, 4), Rect2i(30, 14, 7, 4),
	Rect2i(6, 21, 7, 4), Rect2i(18, 21, 7, 4), Rect2i(30, 21, 7, 4)]
const PLOT_PRICE := [0, 800, 1500, 2500, 4000, 6000]
const GH_PLOT := Rect2i(40, 15, 5, 3)
const HOUSE := Rect2i(20, 2, 8, 4)
const DOOR := Vector2i(23, 5)
const GRETA := Vector2i(29, 8)
const FIRE := Vector2i(16, 8)
const BUILDINGS := {
	"stall": {"name": "Stall", "price": 3000, "lot": Rect2i(2, 2, 8, 4), "pen": Rect2i(2, 7, 9, 4), "cap": 4,
		"info": "Für Kühe und Schafe (bis zu 4 Tiere)."},
	"huehner": {"name": "Hühnerstall", "price": 1500, "lot": Rect2i(39, 2, 6, 3), "pen": Rect2i(37, 6, 9, 4), "cap": 6,
		"info": "Für Hühner (bis zu 6)."},
	"glashaus": {"name": "Gewächshaus", "price": 6000, "lot": Rect2i(39, 13, 7, 6), "pen": Rect2i(0, 0, 0, 0), "cap": 0,
		"info": "Beete, die jede Jahreszeit wachsen und sich selbst bewässern."},
}
## animal: [name, price, product, building]
const ANIMALS := {"huhn": ["Huhn", 400, "ei", "huehner"], "kuh": ["Kuh", 1500, "milch", "stall"], "schaf": ["Schaf", 1000, "wolle", "stall"]}
## crop: [days to ripen, seasons (0-3), regrow days (0 = once), colour]
const CROPS := {
	"ruebe": [2, [0, 2], 0, Color(0.85, 0.45, 0.6)],
	"kartoffel": [3, [0, 2], 0, Color(0.75, 0.6, 0.38)],
	"erdbeere": [4, [0], 2, Color(0.95, 0.2, 0.25)],
	"tomate": [3, [1], 2, Color(0.95, 0.25, 0.15)],
	"mais": [4, [1], 0, Color(0.98, 0.85, 0.3)],
	"melone": [5, [1], 0, Color(0.35, 0.7, 0.3)],
	"kuerbis": [5, [2], 0, Color(0.95, 0.55, 0.15)],
	"kohl": [3, [2, 3], 0, Color(0.55, 0.8, 0.4)],
	"frostbeere": [4, [3], 2, Color(0.45, 0.7, 1.0)],
	"mondblume": [6, [], 0, Color(0.75, 0.45, 1.0)],
}
const PRODUCTS := ["ei", "milch", "wolle"]


static func data() -> Dictionary:
	if not Game.flags.has("farm"):
		Game.flags["farm"] = {"plots": [true, false, false, false, false, false], "b": {}, "till": {}, "crop": {},
			"animals": [], "day": 0, "weather": "klar", "seed": "saat_ruebe"}
	return Game.flags["farm"]


static func day() -> int:
	return int(data().get("day", 0))


static func season() -> int:
	return (day() / SEASON_DAYS) % 4


static func season_name() -> String:
	return SEASONS[season()]


static func day_in_season() -> int:
	return day() % SEASON_DAYS + 1


static func status_line() -> String:
	var wt := str(data().get("weather", "klar"))
	return "%s · Tag %d/%d%s" % [season_name(), day_in_season(), SEASON_DAYS, {"regen": " · Regen", "schnee": " · Schnee"}.get(wt, "")]


static func built(b: String) -> bool:
	return bool(data()["b"].get(b, false))


static func plot_owned(i: int) -> bool:
	return bool(data()["plots"][i])


static func key(t: Vector2i) -> String:
	return "%d,%d" % [t.x, t.y]


static func tile_of(k: String) -> Vector2i:
	var p := k.split(",")
	return Vector2i(int(p[0]), int(p[1]))


static func in_greenhouse(t: Vector2i) -> bool:
	return GH_PLOT.has_point(t)


## -1 = not a field tile, else plot index (6 = greenhouse)
static func plot_at(t: Vector2i) -> int:
	for i in PLOTS.size():
		if (PLOTS[i] as Rect2i).has_point(t):
			return i
	return 6 if GH_PLOT.has_point(t) else -1


static func field_open(i: int) -> bool:
	return built("glashaus") if i == 6 else (i >= 0 and plot_owned(i))


static func seed_of(crop: String) -> String:
	return "saat_" + crop


static func crop_of(seed: String) -> String:
	return seed.substr(5)


static func in_season(crop: String, t: Vector2i) -> bool:
	return in_greenhouse(t) or (CROPS[crop][1] as Array).has(season())


static func season_text(crop: String) -> String:
	var s: Array = CROPS[crop][1]
	if s.is_empty():
		return "nur Gewächshaus"
	return ", ".join(s.map(func(i): return SEASONS[i]))


static func ripe(c: Dictionary) -> bool:
	return int(c["g"]) >= int(CROPS[str(c["k"])][0])


# ------------------------------------------------------------------ map
static func text() -> String:
	var g: Array = []
	for y in H:
		var row := []
		for x in W:
			row.append("T" if x == 0 or y == 0 or x == W - 1 or y == H - 1 else ".")
		g.append(row)
	var put := func(x: int, y: int, c: String) -> void:
		if x >= 0 and y >= 0 and x < W and y < H:
			g[y][x] = c
	# trees along the edge, a little thicker
	for y in H:
		for x in W:
			if (x == 1 or y == 1 or x == W - 2 or y == H - 2) and (x * 7 + y * 13) % 3 == 0:
				put.call(x, y, "T")
	# farmhouse
	for x in range(HOUSE.position.x, HOUSE.end.x):
		put.call(x, HOUSE.position.y, "r")
		put.call(x, HOUSE.position.y + 1, "r")
		put.call(x, HOUSE.position.y + 2, "H")
		put.call(x, HOUSE.position.y + 3, "H")
	put.call(HOUSE.position.x + 1, HOUSE.position.y + 2, "I")
	put.call(HOUSE.end.x - 2, HOUSE.position.y + 2, "I")
	put.call(DOOR.x, DOOR.y, "D")
	# paths
	for y in range(DOOR.y + 1, H):
		put.call(DOOR.x, y, "=")
		put.call(DOOR.x + 1, y, "=")
	for x in range(3, W - 3):
		put.call(x, 11, "=")
		put.call(x, 12, "=")
	for x in range(4, W - 4):
		put.call(x, 19, "=")
	put.call(DOOR.x, H - 1, "U")
	put.call(DOOR.x + 1, H - 1, "U")
	# fences around the fields with an opening facing the path
	for p in PLOTS:
		var r: Rect2i = p
		var gate_y := r.position.y - 1 if r.position.y < 19 else r.end.y
		for x in range(r.position.x - 1, r.end.x + 1):
			for y in [r.position.y - 1, r.end.y]:
				if not (y == gate_y and (x == r.position.x + 3)):
					put.call(x, y, "F")
		for y in range(r.position.y, r.end.y):
			put.call(r.position.x - 1, y, "F")
			put.call(r.end.x, y, "F")
	# animal pens
	for b in ["stall", "huehner"]:
		var pen: Rect2i = BUILDINGS[b]["pen"]
		for x in range(pen.position.x - 1, pen.end.x + 1):
			put.call(x, pen.end.y, "F")
		for y in range(pen.position.y, pen.end.y):
			put.call(pen.position.x - 1, y, "F")
			put.call(pen.end.x, y, "F")
	put.call(FIRE.x, FIRE.y, "!")
	put.call(FIRE.x - 2, FIRE.y, "W")
	# a little pond
	for y in range(24, 28):
		for x in range(40, 45):
			if Vector2(x - 42, (y - 25.5) * 1.4).length() < 2.4:
				put.call(x, y, "~")
	var lines := []
	for row in g:
		lines.append("".join(row))
	return "\n".join(lines)


## After loading the map text: tilled soil, building footprints.
static func apply(world: World) -> void:
	var d := data()
	for k in d["till"]:
		var t := tile_of(k)
		world.set_c(t.x, t.y, "+" if int(d["till"][k]) == 2 else "u")
	for b in BUILDINGS:
		if built(b):
			var lot: Rect2i = BUILDINGS[b]["lot"]
			if b == "glashaus":
				# glass house: only the frame posts block
				for t in [lot.position, Vector2i(lot.end.x - 1, lot.position.y), Vector2i(lot.position.x, lot.end.y - 1), lot.end - Vector2i.ONE]:
					world.set_c(t.x, t.y, "#")
				continue
			for y in range(lot.position.y, lot.end.y):
				for x in range(lot.position.x, lot.end.x):
					world.set_c(x, y, "#")


# ------------------------------------------------------------------ days
static func new_day(main: Node) -> void:
	var d := data()
	d["day"] = int(d["day"]) + 1
	var sea := season()
	var wt := "klar"
	var r := randf()
	if sea == 3:
		wt = "schnee" if r < 0.35 else "klar"
	elif r < (0.35 if sea == 0 else 0.22):
		wt = "regen"
	d["weather"] = wt
	var withered := 0
	var grown := 0
	for k in d["crop"].keys():
		var c: Dictionary = d["crop"][k]
		var t := tile_of(k)
		if not in_season(str(c["k"]), t):
			d["crop"].erase(k)
			withered += 1
			continue
		if int(d["till"].get(k, 1)) == 2 and not ripe(c):
			c["g"] = int(c["g"]) + 1
			grown += 1
	for k in d["till"].keys():
		var t2 := tile_of(k)
		d["till"][k] = 2 if (wt == "regen" or in_greenhouse(t2)) else 1
	for a in d["animals"]:
		if bool(a.get("fed", false)):
			a["ready"] = true
			a["h"] = mini(10, int(a.get("h", 0)) + 1)
		a["fed"] = false
	var msg := "Ein neuer Tag auf dem Hof: %s, Tag %d." % [season_name(), day_in_season()]
	if day_in_season() == 1:
		msg = "Der %s beginnt!" % season_name()
	if wt == "regen":
		msg += " Der Regen gießt deine Felder."
	if withered > 0:
		msg += " %d Pflanzen sind verdorrt (falsche Jahreszeit)." % withered
	if main and main.map_name == NAME:
		Game.toast.emit(msg, Color("c8f0a0"))
		main.weather = wt
		sync_tiles(main)
		main.view.refresh_farm()
	elif grown > 0 or withered > 0:
		Game.toast.emit("Hof: " + msg.trim_prefix("Ein neuer Tag auf dem Hof: "), Color(0.75, 0.9, 0.65, 0.8))


static func sync_tiles(main: Node) -> void:
	var d := data()
	for k in d["till"]:
		var t := tile_of(k)
		var want := "+" if int(d["till"][k]) == 2 else "u"
		if main.world.get_c(t.x, t.y) != want:
			main.world.set_c(t.x, t.y, want)


# ------------------------------------------------------------------ actions
## Width of the row that one action works on (grows with Landwirtschaft).
static func reach() -> int:
	return 5 if float(Game.skills.get("landwirtschaft", 0.0)) >= 50.0 else 3


static func _row(t: Vector2i) -> Array:
	var i := plot_at(t)
	var r: Rect2i = GH_PLOT if i == 6 else PLOTS[i]
	var out := []
	var half := reach() / 2
	for dx in range(-half, half + 1):
		var q := t + Vector2i(dx, 0)
		if r.has_point(q):
			out.append(q)
	return out


## Context action on a field tile. Returns true if handled.
static func interact(main: Node, t: Vector2i) -> bool:
	var i := plot_at(t)
	if i < 0:
		for b in BUILDINGS:
			if not built(b) and (BUILDINGS[b]["lot"] as Rect2i).has_point(t):
				Game.toast.emit("Baugrund: %s für %d Gold. Sprich mit Bäuerin Greta." % [BUILDINGS[b]["name"], BUILDINGS[b]["price"]], Color("ffe080"))
				return true
		return false
	if not field_open(i):
		if i == 6:
			Game.toast.emit("Hier kann ein Gewächshaus entstehen (%d Gold, bei Greta)." % BUILDINGS["glashaus"]["price"], Color("ffe080"))
		else:
			Game.toast.emit("Dieses Feld kannst du bei Bäuerin Greta kaufen (%d Gold)." % PLOT_PRICE[i], Color("ffe080"))
		return true
	var d := data()
	var k := key(t)
	if d["crop"].has(k):
		var c: Dictionary = d["crop"][k]
		if ripe(c):
			_harvest(main, t)
		elif int(d["till"].get(k, 1)) == 1:
			_water(main, t)
		else:
			Game.toast.emit("%s: Tag %d von %d · heute gegossen" % [Items.item_name(str(c["k"])), int(c["g"]) + 1, int(CROPS[str(c["k"])][0])], Color("c0f0c0"))
		return true
	if d["till"].has(k):
		var seed := pick_seed()
		if seed == "":
			if int(d["till"][k]) == 1:
				_water(main, t)
			else:
				Game.toast.emit("Keine Saat. Saatgut gibt es bei Bäuerin Greta.", Color(0.9, 0.85, 0.7))
			return true
		var crop := crop_of(seed)
		if not in_season(crop, t):
			Game.toast.emit("%s wächst nur hier: %s. Jetzt ist %s." % [Items.item_name(crop), season_text(crop), season_name()], Color("ffb080"))
			return true
		var n := 0
		for q in _row(t):
			var qk := key(q)
			if d["till"].has(qk) and not d["crop"].has(qk) and int(Game.inv.get(seed, 0)) > 0:
				Game.inv[seed] = int(Game.inv[seed]) - 1
				d["crop"][qk] = {"k": crop, "g": 0}
				n += 1
		Game.use_skill("landwirtschaft")
		Game.play_sfx("pickup", 0.0)
		Game.toast.emit("%d× %s gesät. Reif in %d Tagen, wenn du täglich gießt." % [n, Items.item_name(crop), int(CROPS[crop][0])], Color("a0ffa0"))
		main.view.refresh_farm()
		return true
	# grass: till
	for q in _row(t):
		var qk2 := key(q)
		if not d["till"].has(qk2):
			d["till"][qk2] = 2 if in_greenhouse(q) else 1
			main.world.set_c(q.x, q.y, "+" if in_greenhouse(q) else "u")
	main.fx.burst(Vector2((t.x + 0.5) * 16.0, (t.y + 0.5) * 16.0), Color("6a4a2a"), 8)
	Game.use_skill("landwirtschaft")
	Game.play_sfx("hit")
	if not Game.flags.get("farm_tip", false):
		Game.flags["farm_tip"] = true
		Game.toast.emit("Umgegraben! Drück noch einmal Aktion, um zu säen, danach täglich zum Gießen.", Color("c8f0a0"))
	return true


static func _water(main: Node, t: Vector2i) -> void:
	var d := data()
	for q in _row(t):
		var qk := key(q)
		if d["till"].has(qk):
			d["till"][qk] = 2
			main.world.set_c(q.x, q.y, "+")
	main.fx.burst(Vector2((t.x + 0.5) * 16.0, (t.y + 0.5) * 16.0), Color("6ab0ff"), 10)
	Game.play_sfx("pickup", 0.0)
	Game.use_skill("landwirtschaft")


static func _harvest(main: Node, t: Vector2i) -> void:
	var d := data()
	var got := {}
	for q in _row(t):
		var qk := key(q)
		if not d["crop"].has(qk):
			continue
		var c: Dictionary = d["crop"][qk]
		if not ripe(c):
			continue
		var crop := str(c["k"])
		var n := 1 + (1 if randf() < float(Game.skills.get("landwirtschaft", 0.0)) / 150.0 + Talents.bonus("gather") else 0)
		if Mastery.on("landwirtschaft"):
			n *= 2
		if Shrines.is_on("gaia"):
			n += 1
		Game.inv[crop] = int(Game.inv.get(crop, 0)) + n
		got[crop] = int(got.get(crop, 0)) + n
		var regrow := int(CROPS[crop][2])
		if regrow > 0:
			c["g"] = int(CROPS[crop][0]) - regrow
		else:
			d["crop"].erase(qk)
		Chronik.count("harvests")
	Game.use_skill("landwirtschaft")
	Game.play_sfx("pickup", 0.0)
	var parts := []
	for k in got:
		parts.append("%d× %s" % [got[k], Items.item_name(k)])
	Game.toast.emit("Ernte: " + ", ".join(parts), Color("a0ffa0"))
	main.view.refresh_farm()
	Game.save_game()


## The seed you chose at Greta if you still have it, else any seed that fits the season.
static func pick_seed() -> String:
	var want := str(data().get("seed", ""))
	if want != "" and int(Game.inv.get(want, 0)) > 0:
		return want
	for crop in CROPS:
		if int(Game.inv.get(seed_of(crop), 0)) > 0 and (CROPS[crop][1] as Array).has(season()):
			return seed_of(crop)
	for crop in CROPS:
		if int(Game.inv.get(seed_of(crop), 0)) > 0:
			return seed_of(crop)
	return ""


# ------------------------------------------------------------------ animals
static func animals_in(b: String) -> int:
	var n := 0
	for a in data()["animals"]:
		if ANIMALS[str(a["k"])][3] == b:
			n += 1
	return n


static func buy_animal(kind: String) -> String:
	var ad: Array = ANIMALS[kind]
	var b: String = ad[3]
	if not built(b):
		return "Zuerst brauchst du einen %s." % BUILDINGS[b]["name"]
	if animals_in(b) >= int(BUILDINGS[b]["cap"]):
		return "Der %s ist voll." % BUILDINGS[b]["name"]
	if int(Game.inv["gold"]) < int(ad[1]):
		return "Nicht genug Gold (%d)." % int(ad[1])
	Game.inv["gold"] -= int(ad[1])
	var n := 1
	for a in data()["animals"]:
		if str(a["k"]) == kind:
			n += 1
	var names := {"huhn": ["Berta", "Gackel", "Federchen", "Henni", "Pünktchen", "Krümel"], "kuh": ["Rosi", "Liese", "Elsa", "Muhla"], "schaf": ["Wolke", "Flocke", "Bärbel", "Lockchen"]}
	var nl: Array = names[kind]
	data()["animals"].append({"k": kind, "n": nl[(n - 1) % nl.size()], "fed": false, "ready": false, "h": 0})
	Game.play_sfx("victory", 0.0)
	return "%s ist jetzt auf deinem Hof!" % ad[0]


## Feed today / collect the product. Returns the toast text.
static func animal_action(a: Dictionary) -> String:
	var ad: Array = ANIMALS[str(a["k"])]
	if bool(a.get("ready", false)):
		var n := 1 + (1 if int(a.get("h", 0)) >= 8 else 0)
		Game.inv[ad[2]] = int(Game.inv.get(ad[2], 0)) + n
		a["ready"] = false
		Game.use_skill("tierkunde")
		Game.play_sfx("pickup", 0.0)
		return "%s gibt dir %d× %s." % [a["n"], n, Items.item_name(str(ad[2]))]
	if bool(a.get("fed", false)):
		return "%s ist satt und zufrieden. %s" % [a["n"], hearts(a)]
	if int(Game.inv.get("futter", 0)) <= 0:
		return "%s schaut dich hungrig an. Du brauchst Tierfutter (Greta, oder aus Mais mahlen)." % a["n"]
	Game.inv["futter"] = int(Game.inv["futter"]) - 1
	a["fed"] = true
	Game.use_skill("tierkunde")
	Game.play_sfx("select", 0.0)
	return "Du fütterst %s. Morgen gibt es %s. %s" % [a["n"], Items.item_name(str(ad[2])), hearts(a)]


static func hearts(a: Dictionary) -> String:
	var h := int(a.get("h", 0)) / 2
	return "♥".repeat(h) + "♡".repeat(5 - h)


# ------------------------------------------------------------------ shop
static func buy_plot(i: int) -> String:
	if plot_owned(i):
		return "Das Feld gehört dir schon."
	if i > 0 and not plot_owned(i - 1):
		return "Kauf zuerst das vorherige Feld."
	if int(Game.inv["gold"]) < PLOT_PRICE[i]:
		return "Nicht genug Gold (%d)." % PLOT_PRICE[i]
	Game.inv["gold"] -= PLOT_PRICE[i]
	data()["plots"][i] = true
	Game.play_sfx("victory", 0.0)
	return "Feld %d gehört jetzt dir." % (i + 1)


static func build(main: Node, b: String) -> String:
	if built(b):
		return "Steht schon."
	var price := int(BUILDINGS[b]["price"])
	if int(Game.inv["gold"]) < price:
		return "Nicht genug Gold (%d)." % price
	Game.inv["gold"] -= price
	data()["b"][b] = true
	if main.map_name == NAME:
		apply(main.world)
		main.view.refresh_farm()
		if b == "glashaus":
			for k in data()["till"]:
				if in_greenhouse(tile_of(k)):
					data()["till"][k] = 2
			sync_tiles(main)
	Game.play_sfx("victory", 0.0)
	return "%s gebaut!" % BUILDINGS[b]["name"]


static func sell_produce() -> String:
	var total := 0
	var n := 0
	for k in CROPS.keys() + PRODUCTS:
		var c := int(Game.inv.get(k, 0))
		if c > 0:
			total += c * Items.price(k)
			n += c
			Game.inv[k] = 0
	if n == 0:
		return "Du hast keine Ernte dabei."
	Game.inv["gold"] += total
	Game.play_sfx("pickup", 0.0)
	return "Greta kauft %d Waren für %d Gold." % [n, total]


static func items() -> Array:
	var out := []
	for c in CROPS:
		out.append(c)
	for c in CROPS:
		out.append(seed_of(c))
	return out + PRODUCTS + ["futter", "gemuesesuppe", "omelett", "erdbeermilch", "maisbrot", "frosttorte", "kuerbiskuchen"]
