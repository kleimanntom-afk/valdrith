class_name Home
## Your own house in Hollerbrunn: storage chest, boss trophies, herb garden.

const NAME := "heim"
const PRICE := 4000
const GROW_SECS := 900.0  # 15 minutes real time
## [flag, trophy name, color]
const TROPHIES := [
	["boss_dead", "Morgraths Schädel", Color(0.9, 0.85, 0.75)],
	["boss2_dead", "Ulgras Hexenkessel", Color(0.5, 0.9, 0.45)],
	["boss3_dead", "Kaldors Frostherz", Color(0.6, 0.85, 1.3)],
	["boss4_dead", "Zirras Sanduhr", Color(1.25, 1.0, 0.55)],
	["boss5_dead", "Krone des Schattenkönigs", Color(0.6, 0.45, 0.9)],
	["rift_29", "Abbild des Weltenherzens", Color(1.0, 0.75, 1.3)],
	["boss7_dead", "Auge von Xal'Vereth", Color(1.0, 0.2, 0.35)],
	["boss_see_dead", "Schuppe der Tiefenmutter", Color(0.35, 0.95, 0.95)],
]
## garden seeds: inventory item -> [harvest item, min, max]
const SEEDS := {"kraeuter": ["kraeuter", 4, 7], "pilze": ["pilze", 3, 5]}
const KEEP_OUT := ["gold", "boot", "zuegel", "angel", "seekarte", "splitter", "schluessel"]

const LAYOUT := [
	"####################",
	"#t9____V__V____9__t#",
	"#__________________#",
	"#^_^_^_^__________z#",
	"#_______8____!_____#",
	"#__________________#",
	"#^_^_^_^___W___$___#",
	"#__________________#",
	"#**_**_____________#",
	"#__________________#",
	"#########UU#########",
]
## trophy pedestal tiles in TROPHIES order, garden beds in order
const TROPHY_TILES := [Vector2i(1, 3), Vector2i(3, 3), Vector2i(5, 3), Vector2i(7, 3),
	Vector2i(1, 6), Vector2i(3, 6), Vector2i(5, 6), Vector2i(7, 6)]
const BED_TILES := [Vector2i(1, 8), Vector2i(2, 8), Vector2i(4, 8), Vector2i(5, 8)]


static func owned() -> bool:
	return Game.flags.get("home_owned", false)


static func text() -> String:
	return "\n".join(LAYOUT)


static func trophy_count() -> int:
	var n := 0
	for t in TROPHIES:
		if Game.flags.get(t[0], false):
			n += 1
	return n


## +2 max HP per trophy on display (only once you own the house).
static func hp_bonus() -> float:
	return 2.0 * trophy_count() if owned() else 0.0


static func stash() -> Dictionary:
	if not Game.flags.has("stash"):
		Game.flags["stash"] = {}
	return Game.flags["stash"]


static func store(id: String, n: int) -> void:
	n = mini(n, int(Game.inv.get(id, 0)))
	if n <= 0:
		return
	Game.inv[id] = int(Game.inv[id]) - n
	var s := stash()
	s[id] = int(s.get(id, 0)) + n


static func take(id: String, n: int) -> void:
	var s := stash()
	n = mini(n, int(s.get(id, 0)))
	if n <= 0:
		return
	s[id] = int(s[id]) - n
	if int(s[id]) <= 0:
		s.erase(id)
	Game.inv[id] = int(Game.inv.get(id, 0)) + n


static func bed(i: int) -> Dictionary:
	return Game.flags.get("garden_%d" % i, {})


## 0..1 growth of a bed, -1 = empty
static func growth(i: int) -> float:
	var b := bed(i)
	if b.is_empty():
		return -1.0
	var mult := 0.5 if Shrines.is_on("gaia") else 1.0
	return clampf((Time.get_unix_time_from_system() - float(b["t"])) / (GROW_SECS * mult), 0.0, 1.0)
