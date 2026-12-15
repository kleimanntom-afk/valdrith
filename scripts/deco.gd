class_name Deco
## v2.2: furnish your farmhouse. Furniture items "moebel_<id>" are bought from the carpenter
## (Zimmermann Anselm in Hollerbrunn), built at a workbench or found as rare loot,
## then placed, rotated and stored again in your house. Floor and wall colour are free to pick.

const D := "res://assets/dungeon/%s.gltf.glb"
const HW := "res://assets/halloween/%s.gltf"
## id: [name, model, scale, price (0 = not sold), source, solid, light]
const LIST := {
	"stuhl": ["Holzstuhl", D % "chair", 0.42, 60, "shop", false, false],
	"hocker": ["Hocker", D % "stool", 0.42, 0, "craft", false, false],
	"tisch_klein": ["Kleiner Tisch", D % "table_small", 0.42, 120, "shop", true, false],
	"tisch": ["Tisch mit Decke", D % "table_medium_tablecloth", 0.42, 240, "shop", true, false],
	"tafel": ["Festtafel", D % "table_long_tablecloth_decorated_A", 0.36, 520, "shop", true, false],
	"bank": ["Verzierte Bank", HW % "bench_decorated", 0.5, 180, "shop", true, false],
	"regal": ["Bücherregal", D % "shelves", 0.42, 280, "shop", true, false],
	"regal_gross": ["Großes Regal", D % "shelf_large", 0.42, 340, "shop", true, false],
	"bett": ["Himmelbett", D % "bed_decorated", 0.42, 650, "shop", true, false],
	"truhe": ["Große Truhe", D % "trunk_large_A", 0.42, 300, "shop", true, false],
	"kerzen": ["Kerzenständer", D % "candle_triple", 0.5, 70, "shop", false, true],
	"laterne": ["Stehlaterne", HW % "lantern_standing", 0.55, 160, "shop", false, true],
	"banner_rot": ["Rotes Banner", D % "banner_patternA_red", 0.42, 180, "shop", true, false],
	"banner_blau": ["Blaues Banner", D % "banner_patternB_blue", 0.42, 180, "shop", true, false],
	"teller": ["Gedeckter Teller", D % "plate_food_A", 0.5, 40, "shop", false, false],
	"fass": ["Fässerstapel", D % "barrel_small_stack", 0.42, 0, "craft", true, false],
	"kisten": ["Kistenstapel", D % "crates_stacked", 0.42, 0, "craft", true, false],
	"weinfass": ["Weinfass", D % "keg_decorated", 0.42, 0, "craft", true, false],
	"teppich_rot": ["Roter Teppich", "rug", 1.0, 90, "shop", false, false],
	"teppich_blau": ["Blauer Teppich", "rug", 1.0, 90, "shop", false, false],
	"teppich_gruen": ["Grüner Teppich", "rug", 1.0, 90, "shop", false, false],
	"teppich_gold": ["Goldener Prunkteppich", "rug", 1.0, 0, "loot", false, false],
	"waffenwand": ["Goldene Waffenwand", D % "sword_shield_gold", 0.45, 0, "loot", true, false],
	"prunksaeule": ["Prunksäule", D % "pillar_decorated", 0.42, 0, "loot", true, false],
	"goldschatz": ["Goldschatz", D % "coin_stack_large", 0.5, 0, "loot", false, false],
	"schaedelkerze": ["Schädelkerze", HW % "skull_candle", 0.6, 0, "loot", false, true],
	"geisterkuerbis": ["Geisterkürbis", HW % "pumpkin_orange_jackolantern", 0.55, 0, "loot", false, true],
	"wappen_gruen": ["Waldhüter-Wappen", D % "banner_shield_green", 0.42, 0, "loot", true, false],
}
const RUG_COL := {"teppich_rot": Color(0.55, 0.12, 0.12), "teppich_blau": Color(0.15, 0.22, 0.5), "teppich_gruen": Color(0.16, 0.38, 0.2), "teppich_gold": Color(0.75, 0.55, 0.15)}
## wood finishes: [name, tint]
const WOODS := [["Eiche", Color(1, 1, 1)], ["Birke", Color(1.25, 1.18, 1.05)], ["Nussbaum", Color(0.72, 0.58, 0.48)],
	["Ebenholz", Color(0.42, 0.36, 0.34)], ["Rotholz", Color(1.1, 0.68, 0.55)], ["Grauholz", Color(0.85, 0.88, 0.92)]]
## workbench recipes
const CRAFT := {"hocker": {"holz": 3}, "fass": {"holz": 5, "erz": 1}, "kisten": {"holz": 6}, "weinfass": {"holz": 6, "erz": 2}}
const FLOORS := [["holz", "Eichendielen", Color(0.42, 0.3, 0.2)], ["dunkel", "Dunkles Holz", Color(0.24, 0.16, 0.11)],
	["stein", "Steinfliesen", Color(0.38, 0.37, 0.36)], ["sand", "Sandstein", Color(0.55, 0.46, 0.32)], ["marmor", "Weißer Marmor", Color(0.7, 0.68, 0.64)]]
const WALLS := [["Lehm", Color(0.55, 0.45, 0.36)], ["Weißkalk", Color(0.78, 0.75, 0.7)], ["Ochsenblut", Color(0.5, 0.2, 0.18)],
	["Waldgrün", Color(0.25, 0.38, 0.28)], ["Nachtblau", Color(0.2, 0.24, 0.4)], ["Ocker", Color(0.7, 0.55, 0.28)]]


static func is_item(id: String) -> bool:
	return id.begins_with("moebel_") and LIST.has(id.substr(7))


static func item(k: String) -> String:
	return "moebel_" + k


static func key_of(id: String) -> String:
	return id.substr(7)


static func name(id: String) -> String:
	return str(LIST[key_of(id)][0])


static func price(id: String) -> int:
	var p := int(LIST[key_of(id)][3])
	return p if p > 0 else 400


static func placed() -> Dictionary:
	if not Game.flags.has("deco"):
		Game.flags["deco"] = {}
	return Game.flags["deco"]


static func at(t: Vector2i) -> Dictionary:
	return placed().get("%d,%d" % [t.x, t.y], {})


static func floor_col() -> Color:
	var f := str(Game.flags.get("home_floor", "holz"))
	for e in FLOORS:
		if e[0] == f:
			return e[2]
	return FLOORS[0][2]


static func wall_col() -> Color:
	return WALLS[clampi(int(Game.flags.get("home_wall", 0)), 0, WALLS.size() - 1)][1]


## Free floor tile in the house where furniture may stand (keeps the exit clear).
static func can_place(world: World, t: Vector2i) -> bool:
	var c := world.get_c(t.x, t.y)
	if c != "_" and c != "R":
		return false
	for d in [Vector2i(0, 1), Vector2i(0, 2)]:
		if world.get_c(t.x + d.x, t.y + d.y) == "U":
			return false
	return true


static func set_wood(main: Node, t: Vector2i, w: int) -> void:
	var e := at(t)
	if e.is_empty():
		return
	e["w"] = w
	main.view.refresh_home()


static func wood_tint(e: Dictionary) -> Color:
	return WOODS[clampi(int(e.get("w", 0)), 0, WOODS.size() - 1)][1]


static func place(main: Node, t: Vector2i, k: String, rot: int, wood := 0) -> String:
	var id := item(k)
	if int(Game.inv.get(id, 0)) <= 0:
		return "Du hast kein %s." % name(id)
	if not at(t).is_empty():
		return "Hier steht schon etwas."
	if main.player and main.world.tile_at(main.player.position) == t and bool(LIST[k][5]):
		return "Du stehst selbst auf dem Platz."
	Game.inv[id] = int(Game.inv[id]) - 1
	placed()["%d,%d" % [t.x, t.y]] = {"k": k, "r": rot, "w": wood}
	if bool(LIST[k][5]):
		main.world.set_c(t.x, t.y, "R")
	main.view.refresh_home()
	Game.play_sfx("select", 0.0)
	return "%s aufgestellt." % name(id)


static func rotate(main: Node, t: Vector2i) -> void:
	var e := at(t)
	if e.is_empty():
		return
	e["r"] = (int(e["r"]) + 1) % 4
	main.view.refresh_home()


static func store(main: Node, t: Vector2i) -> String:
	var e := at(t)
	if e.is_empty():
		return ""
	placed().erase("%d,%d" % [t.x, t.y])
	Game.add_item(item(str(e["k"])), 1, false)
	if main.world.get_c(t.x, t.y) == "R":
		main.world.set_c(t.x, t.y, "_")
	main.view.refresh_home()
	return "%s eingelagert." % name(item(str(e["k"])))


## Called after the house map is loaded: solid furniture blocks its tile.
static func apply(world: World) -> void:
	for k in placed():
		var e: Dictionary = placed()[k]
		var p := str(k).split(",")
		if LIST.has(str(e["k"])) and bool(LIST[str(e["k"])][5]):
			world.set_c(int(p[0]), int(p[1]), "R")


static func buy(k: String) -> String:
	var p := int(LIST[k][3])
	if p <= 0:
		return "Nicht im Angebot."
	if int(Game.inv["gold"]) < p:
		return "Nicht genug Gold (%d)." % p
	Game.inv["gold"] -= p
	Game.add_item(item(k), 1, false)
	Game.play_sfx("pickup", 0.0)
	return "%s gekauft. Stell es in deinem Haus auf (Aktion auf einen freien Platz)." % name(item(k))


## A rare furniture piece for chests and bosses ("" = none this time).
static func roll_loot(chance: float) -> String:
	if randf() >= chance:
		return ""
	var pool := []
	for k in LIST:
		if LIST[k][4] == "loot":
			pool.append(k)
	return item(pool[randi() % pool.size()])
