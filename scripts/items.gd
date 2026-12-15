class_name Items
extends RefCounted
## Equipment database. Stats: atk (melee), bow, def, block, hp, mana, regen.

const SLOTS := ["waffe", "bogen", "ruestung", "helm", "schild", "handschuhe", "stiefel", "umhang", "amulett", "ring"]
const SLOT_NAMES := {"waffe": "Waffe", "bogen": "Bogen", "ruestung": "Rüstung", "helm": "Helm", "schild": "Schild",
	"handschuhe": "Handschuhe", "stiefel": "Stiefel", "umhang": "Umhang", "amulett": "Amulett", "ring": "Ring"}

## Base item types. Generated ids are "base", "base:tier" or "base:tier:affix[+affix]".
const BASES := {
	"dolch": {"name": "Dolch", "slot": "waffe", "atk": 1, "crit": 0.06, "price": 15},
	"kurzschwert": {"name": "Kurzschwert", "slot": "waffe", "atk": 0, "price": 20},
	"saebel": {"name": "Säbel", "slot": "waffe", "atk": 2, "crit": 0.03, "price": 70},
	"langschwert": {"name": "Langschwert", "slot": "waffe", "atk": 3, "price": 120},
	"streitkolben": {"name": "Streitkolben", "slot": "waffe", "atk": 4, "price": 160},
	"kriegsaxt": {"name": "Kriegsaxt", "slot": "waffe", "atk": 6, "speed": -3, "price": 260},
	"zweihaender": {"name": "Zweihänder", "slot": "waffe", "atk": 8, "speed": -6, "price": 340},
	"kampfstab": {"name": "Kampfstab", "slot": "waffe", "atk": 1, "spell": 3, "price": 90},
	"zauberstab": {"name": "Zauberstab", "slot": "waffe", "spell": 5, "mana": 5, "price": 180},
	"kurzbogen": {"name": "Kurzbogen", "slot": "bogen", "bow": 0, "price": 20},
	"jagdbogen": {"name": "Jagdbogen", "slot": "bogen", "bow": 2, "price": 80},
	"langbogen": {"name": "Langbogen", "slot": "bogen", "bow": 3, "price": 150},
	"kompositbogen": {"name": "Kompositbogen", "slot": "bogen", "bow": 6, "price": 300},
	"armbrust": {"name": "Armbrust", "slot": "bogen", "bow": 8, "speed": -3, "price": 380},
	"robe": {"name": "Robe", "slot": "ruestung", "def": 1, "mana": 8, "spell": 1, "price": 50},
	"lederwams": {"name": "Lederwams", "slot": "ruestung", "def": 2, "price": 60},
	"nietenleder": {"name": "Nietenleder", "slot": "ruestung", "def": 3, "price": 130},
	"kettenhemd": {"name": "Kettenhemd", "slot": "ruestung", "def": 5, "price": 220},
	"schuppenpanzer": {"name": "Schuppenpanzer", "slot": "ruestung", "def": 7, "speed": -2, "price": 340},
	"plattenruestung": {"name": "Plattenrüstung", "slot": "ruestung", "def": 9, "speed": -4, "price": 480},
	"kapuze": {"name": "Kapuze", "slot": "helm", "def": 0, "mana": 5, "price": 25},
	"lederkappe": {"name": "Lederkappe", "slot": "helm", "def": 1, "price": 30},
	"eisenhelm": {"name": "Eisenhelm", "slot": "helm", "def": 3, "price": 110},
	"visierhelm": {"name": "Visierhelm", "slot": "helm", "def": 4, "price": 200},
	"holzschild": {"name": "Holzschild", "slot": "schild", "def": 1, "block": 0.05, "price": 50},
	"rundschild": {"name": "Rundschild", "slot": "schild", "def": 2, "block": 0.08, "price": 110},
	"eisenschild": {"name": "Eisenschild", "slot": "schild", "def": 3, "block": 0.10, "price": 180},
	"turmschild": {"name": "Turmschild", "slot": "schild", "def": 5, "block": 0.14, "speed": -3, "price": 300},
	"lederhandschuhe": {"name": "Lederhandschuhe", "slot": "handschuhe", "def": 1, "price": 30},
	"panzerhandschuhe": {"name": "Panzerhandschuhe", "slot": "handschuhe", "def": 2, "atk": 1, "price": 120},
	"lederstiefel": {"name": "Lederstiefel", "slot": "stiefel", "def": 1, "speed": 3, "price": 35},
	"panzerstiefel": {"name": "Panzerstiefel", "slot": "stiefel", "def": 3, "price": 140},
	"umhang": {"name": "Umhang", "slot": "umhang", "def": 1, "hp": 4, "price": 40},
	"amulett": {"name": "Amulett", "slot": "amulett", "mana": 4, "price": 60},
	"ring": {"name": "Ring", "slot": "ring", "hp": 3, "price": 50},
}

const TIERS := ["", "Stahl", "Mithril", "Runen", "Drachen", "Sternen", "Äther", "Riss", "Urzeit", "Weltenherz", "Ewigkeits", "Sternenherz", "Ursprungs"]
const TIER_MULT := [1.0, 1.6, 2.3, 3.1, 4.0, 5.0, 6.1, 7.3, 8.6, 10.0, 11.6, 13.4, 15.5]

const AFFIXES := {
	"baer": {"name": "des Bären", "hp": 8},
	"wolf": {"name": "des Wolfes", "atk": 1.5},
	"falke": {"name": "des Falken", "bow": 1.5},
	"fuchs": {"name": "des Fuchses", "crit": 0.03},
	"eule": {"name": "der Eule", "mana": 6, "regen": 0.4},
	"wehr": {"name": "der Wehr", "def": 1.2},
	"wind": {"name": "des Windes", "speed": 3},
	"flamme": {"name": "der Flamme", "spell": 1.5},
	"igel": {"name": "des Igels", "block": 0.03},
	# v2.0 resistances (fire, frost, poison, shadow)
	"salamander": {"name": "des Salamanders", "res_fire": 0.08},
	"eisbaer": {"name": "des Eisbären", "res_frost": 0.08},
	"natter": {"name": "der Natter", "res_poison": 0.08},
	"mond": {"name": "des Mondes", "res_shadow": 0.08},
	"drache": {"name": "des Drachen", "res_all": 0.04, "hp": 4},
	# hybrid affixes (weapons and bows only): cast a spell on hit
	"glut": {"name": "der Glut", "proc": "feuerball", "chance": 0.3},
	"frost": {"name": "des Frostes", "proc": "frostlanze", "chance": 0.3},
	"donner": {"name": "des Donners", "proc": "kettenblitz", "chance": 0.25},
	# Weltenherz-Modus (New Game+) only
	"blut": {"name": "des Blutdursts", "leech": 0.03, "ng": 1},
	"aether": {"name": "des Äthers", "atk": 1.0, "bow": 1.0, "spell": 1.0, "hp": 4, "ng": 1},
	"zeit": {"name": "der Zeit", "cdr": 0.1, "ng": 1},
	"glueck": {"name": "des Glücks", "luck": 0.15, "ng": 1},
}
const PROC_AFFIXES := ["glut", "frost", "donner"]

## Unique, hand-made items (orange).
const UNIQUES := {
	"runenklinge": {"name": "Runenklinge", "slot": "waffe", "atk": 10, "crit": 0.05, "price": 600},
	"frostklinge": {"name": "Frostklinge Kaldors", "slot": "waffe", "atk": 15, "speed": 3, "price": 900},
	"sonnenamulett": {"name": "Sonnenamulett", "slot": "amulett", "spell": 8, "mana": 25, "regen": 1.5, "price": 900},
	"schattenplatte": {"name": "Schattenplatte", "slot": "ruestung", "def": 18, "hp": 30, "price": 1500},
	"ring_kraft": {"name": "Ring der Kraft", "slot": "ring", "atk": 2, "price": 200},
	"ring_mana": {"name": "Ring des Mondes", "slot": "ring", "mana": 15, "regen": 1.5, "price": 250},
	"ring_leben": {"name": "Ring des Lebens", "slot": "ring", "hp": 20, "price": 300},
	"knochenkrone": {"name": "Knochenkrone", "slot": "helm", "def": 5, "spell": 4, "mana": 10, "price": 700},
	"sturmbogen": {"name": "Sturmbogen", "slot": "bogen", "bow": 14, "speed": 4, "price": 1100},
	"nebelumhang": {"name": "Nebelumhang", "slot": "umhang", "def": 3, "speed": 6, "hp": 10, "price": 650},
	"wanderstiefel": {"name": "Siebenmeilenstiefel", "slot": "stiefel", "def": 2, "speed": 12, "price": 800},
	"titanenhand": {"name": "Titanenfaust", "slot": "handschuhe", "def": 4, "atk": 5, "price": 850},
	# hybrid uniques
	"glutklinge": {"name": "Glutklinge", "slot": "waffe", "atk": 9, "spell": 4, "proc": "feuerball", "chance": 0.45, "price": 900, "minlvl": 6},
	"eiszahn": {"name": "Eiszahn", "slot": "waffe", "atk": 16, "spell": 6, "proc": "frostlanze", "chance": 0.4, "price": 1400, "minlvl": 12},
	"donnerruf": {"name": "Donnerruf", "slot": "bogen", "bow": 18, "spell": 8, "proc": "kettenblitz", "chance": 0.35, "price": 1800, "minlvl": 16},
	"aschenbogen": {"name": "Aschenbogen", "slot": "bogen", "bow": 26, "spell": 10, "proc": "feuerball", "chance": 0.5, "price": 2600, "minlvl": 22},
	"weltenschneide": {"name": "Weltenschneide", "slot": "waffe", "atk": 48, "spell": 16, "crit": 0.06, "proc": "kettenblitz", "chance": 0.35, "price": 5000, "minlvl": 26},
	"herz_der_erstgeborenen": {"name": "Herz der Erstgeborenen", "slot": "amulett", "spell": 24, "mana": 60, "regen": 3.0, "hp": 40, "price": 5000, "minlvl": 24},
	# faction rewards (rank "Geehrt"), never random loot
	"garde_umhang": {"name": "Umhang der Königsgarde", "slot": "umhang", "def": 10, "hp": 40, "block": 0.04, "price": 1500, "faction": true},
	"zirkel_ring": {"name": "Siegelring des Zirkels", "slot": "ring", "spell": 14, "mana": 30, "regen": 2.0, "price": 1500, "faction": true},
	"liga_amulett": {"name": "Goldkette der Händlerliga", "slot": "amulett", "atk": 6, "bow": 6, "hp": 25, "crit": 0.05, "speed": 6, "price": 1500, "faction": true},
	"waldhueter_bogen": {"name": "Bogen der Waldhüter", "slot": "bogen", "bow": 30, "speed": 6, "crit": 0.06, "proc": "frostlanze", "chance": 0.3, "price": 1500, "faction": true},
}

## Legendary items (red): only bosses and rift guardians can drop them, by chance.
## Id "leg:<key>:<level>": stats grow with the level of the boss that dropped it.
const LEGENDARIES := {
	"sonnenbrecher": {"name": "Sonnenbrecher", "base": "zweihaender", "mult": 1.7, "extra": {"crit": 0.08, "proc": "feuersturm", "chance": 0.18, "hp": 12}},
	"klinge_des_tempus": {"name": "Klinge des Tempus", "base": "saebel", "mult": 1.8, "extra": {"speed": 14, "crit": 0.12, "proc": "kettenblitz", "chance": 0.3}},
	"umbras_kuss": {"name": "Umbras Kuss", "base": "dolch", "mult": 2.2, "extra": {"crit": 0.2, "speed": 8, "proc": "frostlanze", "chance": 0.35}},
	"aetherstab": {"name": "Ätherstab des Zirkels", "base": "zauberstab", "mult": 1.8, "extra": {"mana": 30, "regen": 3.0, "proc": "kettenblitz", "chance": 0.4}},
	"gaias_sehne": {"name": "Gaias Sehne", "base": "kompositbogen", "mult": 1.75, "extra": {"speed": 8, "crit": 0.1, "proc": "frostlanze", "chance": 0.35}},
	"sternenfall": {"name": "Sternenfall", "base": "langbogen", "mult": 1.8, "extra": {"crit": 0.08, "proc": "feuerball", "chance": 0.55, "spell": 6}},
	"ferrums_bollwerk": {"name": "Ferrums Bollwerk", "base": "plattenruestung", "mult": 1.7, "extra": {"hp": 50, "regen": 1.5, "speed": 4}},
	"mantel_der_leere": {"name": "Mantel der Leere", "base": "robe", "mult": 2.0, "extra": {"mana": 50, "spell": 10, "hp": 25, "speed": 6}},
	"krone_der_waechter": {"name": "Krone der Wächter", "base": "visierhelm", "mult": 1.8, "extra": {"hp": 30, "spell": 6, "regen": 1.5}},
	"wall_von_hollerbrunn": {"name": "Wall von Hollerbrunn", "base": "turmschild", "mult": 1.7, "extra": {"block": 0.12, "hp": 35}},
	"solis_herz": {"name": "Solis' Herz", "base": "", "slot": "amulett", "stats": {"hp": 3.0, "spell": 1.4, "mana": 2.0, "atk": 0.8}, "extra": {"regen": 2.5}},
	"ring_der_ersten_flamme": {"name": "Ring der ersten Flamme", "base": "", "slot": "ring", "stats": {"atk": 1.0, "bow": 1.0, "spell": 1.0, "hp": 1.5}, "extra": {"crit": 0.08}},
}

const RARITY_COLORS := [Color("e8e8e8"), Color("70a8ff"), Color("ffd860"), Color("ff9a3a"), Color("ff4a5a"), Color("40e090")]
const RARITY_NAMES := ["Gewöhnlich", "Magisch", "Selten", "Einzigartig", "Legendär", "Set"]

## ------------------------------------------------------------------ gems & sockets
## Gem ids: "gem:<type>:<grade>" (grade 1..3). In gear the socket part is ":s<codes>" with codes joined by "."
## ("R3" = makelloser Rubin, "_" = empty socket).
const GEMS := {
	"rubin": {"name": "Rubin", "code": "R", "col": Color("e04050"), "stats": {"atk": 3.0, "bow": 3.0}},
	"saphir": {"name": "Saphir", "code": "S", "col": Color("4080ff"), "stats": {"spell": 3.0, "mana": 8.0}},
	"smaragd": {"name": "Smaragd", "code": "E", "col": Color("40d070"), "stats": {"hp": 12.0}},
	"topas": {"name": "Topas", "code": "T", "col": Color("ffc040"), "stats": {"crit": 0.02}},
	"onyx": {"name": "Onyx", "code": "O", "col": Color("6a5a7a"), "stats": {"def": 3.0}},
	"diamant": {"name": "Diamant", "code": "D", "col": Color("e8f4ff"), "stats": {"atk": 1.5, "bow": 1.5, "spell": 1.5, "hp": 5.0, "def": 1.5}},
}
const GEM_GRADES := ["", "Roher", "Geschliffener", "Makelloser"]
const GEM_MULT := [0.0, 1.0, 2.2, 4.0]


static func is_gem(id: String) -> bool:
	return id.begins_with("gem:")


static func gem_type_of_code(c: String) -> String:
	for g in GEMS:
		if GEMS[g]["code"] == c:
			return g
	return ""


static func gem_name(id: String) -> String:
	var p := id.split(":")
	if p.size() < 3 or not GEMS.has(p[1]):
		return id
	return "%s %s" % [GEM_GRADES[clampi(int(p[2]), 1, 3)], GEMS[p[1]]["name"]]


static func gem_stats(id: String) -> Dictionary:
	var p := id.split(":")
	if p.size() < 3 or not GEMS.has(p[1]):
		return {}
	var m: float = GEM_MULT[clampi(int(p[2]), 1, 3)]
	var out := {}
	for k in GEMS[p[1]]["stats"]:
		out[k] = float(GEMS[p[1]]["stats"][k]) * m
	return out


static func roll_gem(level: int) -> String:
	var keys := ["rubin", "saphir", "smaragd", "topas", "onyx", "rubin", "saphir", "smaragd", "onyx"]
	var t: String = "diamant" if randf() < 0.06 else keys[randi() % keys.size()]
	var g := 1
	if randf() < 0.1 + level * 0.012:
		g = 2
	if randf() < 0.01 + level * 0.004:
		g = 3
	return "gem:%s:%d" % [t, g]


## Splits a gear id into the id without sockets and the socket codes.
static func split_sockets(id: String) -> Array:
	var parts := id.split(":")
	var codes: PackedStringArray = PackedStringArray()
	var rest := []
	for i in parts.size():
		if i > 0 and parts[i].begins_with("s") and (parts[i].length() == 1 or parts[i].substr(1, 1) in ["_", "R", "S", "E", "T", "O", "D"]):
			codes = parts[i].substr(1).split(".") if parts[i].length() > 1 else PackedStringArray()
		else:
			rest.append(parts[i])
	return [":".join(rest), codes]


static func with_sockets(base_id: String, codes: Array) -> String:
	if codes.is_empty():
		return base_id
	return base_id + ":s" + ".".join(codes)


static func socket_codes(id: String) -> Array:
	return Array(split_sockets(id)[1])


static func max_sockets(id: String) -> int:
	var d := def(id)
	if d.is_empty() or d.get("slot", "") in ["ring", "amulett"]:
		return 1
	return 3 if int(d.get("rarity", 0)) >= 4 else 2


## ------------------------------------------------------------------ set gear
## Ids "set:<set>:<slot>:<level>". Bonuses for 2 and 4 worn pieces.
const SETS := {
	"wolfsrudel": {"name": "Wolfsrudel des Nordens", "slots": ["helm", "ruestung", "handschuhe", "stiefel"],
		"bases": {"helm": "visierhelm", "ruestung": "schuppenpanzer", "handschuhe": "panzerhandschuhe", "stiefel": "panzerstiefel"},
		"names": {"helm": "Wolfshelm", "ruestung": "Wolfspelzpanzer", "handschuhe": "Wolfsklauen", "stiefel": "Wolfsläufer"},
		"bonus2": {"atk": 8.0}, "bonus4": {"crit": 0.1, "speed": 8.0}, "text2": "Angriff +8", "text4": "Krit +10 %, Tempo +8"},
	"sternenwandler": {"name": "Gewänder des Sternenwanderers", "slots": ["helm", "ruestung", "amulett", "ring"],
		"bases": {"helm": "kapuze", "ruestung": "robe", "amulett": "amulett", "ring": "ring"},
		"names": {"helm": "Sternenkapuze", "ruestung": "Sternenrobe", "amulett": "Sternenamulett", "ring": "Sternenring"},
		"bonus2": {"spell": 10.0, "mana": 30.0}, "bonus4": {"spell": 20.0, "regen": 3.0}, "text2": "Magie +10, Mana +30", "text4": "Magie +20, Manaregen +3"},
	"falkenauge": {"name": "Rüstung des Falkenauges", "slots": ["umhang", "handschuhe", "stiefel", "bogen"],
		"bases": {"umhang": "umhang", "handschuhe": "lederhandschuhe", "stiefel": "lederstiefel", "bogen": "kompositbogen"},
		"names": {"umhang": "Falkenumhang", "handschuhe": "Falkenhandschuhe", "stiefel": "Falkenstiefel", "bogen": "Falkenbogen"},
		"bonus2": {"bow": 8.0}, "bonus4": {"crit": 0.08, "speed": 10.0}, "text2": "Bogen +8", "text4": "Krit +8 %, Tempo +10"},
	"bollwerk": {"name": "Bollwerk von Eisenwacht", "slots": ["helm", "ruestung", "schild", "stiefel"],
		"bases": {"helm": "eisenhelm", "ruestung": "plattenruestung", "schild": "turmschild", "stiefel": "panzerstiefel"},
		"names": {"helm": "Bollwerkhelm", "ruestung": "Bollwerkpanzer", "schild": "Bollwerkschild", "stiefel": "Bollwerkstiefel"},
		"bonus2": {"def": 15.0, "hp": 40.0}, "bonus4": {"block": 0.1, "hp": 80.0}, "text2": "Rüstung +15, Leben +40", "text4": "Block +10 %, Leben +80"},
}


static func roll_set(level: int) -> String:
	var sk := SETS.keys()
	var s: String = sk[randi() % sk.size()]
	var slots: Array = SETS[s]["slots"]
	return "set:%s:%s:%d" % [s, slots[randi() % slots.size()], clampi(level, 1, 40)]


static func _set_item(id: String) -> Dictionary:
	var p := id.split(":")
	if p.size() < 4 or not SETS.has(p[1]) or not SETS[p[1]]["bases"].has(p[2]):
		return {}
	var S: Dictionary = SETS[p[1]]
	var lvl := clampi(int(p[3]), 1, 40)
	var tier := clampi(tier_for_level(lvl) + 1, 0, TIERS.size() - 1)
	var d: Dictionary = def("%s:%d" % [S["bases"][p[2]], tier]).duplicate()
	for k in ["atk", "bow", "def", "hp", "mana", "spell"]:
		if d.has(k):
			d[k] = roundf(float(d[k]) * 1.35 + 1.0)
	d["name"] = S["names"][p[2]]
	d["rarity"] = 5
	d["set"] = p[1]
	d["level"] = lvl
	d["price"] = 800 + 150 * lvl
	return d

static var _cache := {}


static func def(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var d := {}
	var sp: Array = split_sockets(id) if id.contains(":s") and not id.begins_with("gem:") else [id, PackedStringArray()]
	if str(sp[0]) != id:
		var codes: PackedStringArray = sp[1]
		var bd := def(str(sp[0]))
		if bd.is_empty():
			_cache[id] = {}
			return {}
		d = bd.duplicate()
		d["sockets"] = codes.size()
		var gems := []
		for c in codes:
			if c == "_" or c.length() < 2:
				continue
			var gid := "gem:%s:%s" % [gem_type_of_code(c.substr(0, 1)), c.substr(1)]
			gems.append(gid)
			var gs := gem_stats(gid)
			for k in gs:
				d[k] = float(d.get(k, 0.0)) + gs[k]
		d["gems"] = gems
		d["price"] = int(d.get("price", 0)) + 40 * codes.size()
		_cache[id] = d
		return d
	if UNIQUES.has(id):
		d = UNIQUES[id].duplicate()
		d["rarity"] = 3
	elif id.begins_with("set:"):
		d = _set_item(id)
	elif id.begins_with("leg:"):
		d = _legendary(id)
	else:
		var parts := id.split(":")
		if BASES.has(parts[0]):
			var b: Dictionary = BASES[parts[0]]
			var tier := int(parts[1]) if parts.size() > 1 else 0
			tier = clampi(tier, 0, TIERS.size() - 1)
			var m: float = TIER_MULT[tier]
			d = {"slot": b["slot"], "base": parts[0], "tier": tier}
			for k in ["atk", "bow", "def", "hp", "mana", "spell"]:
				if b.has(k):
					d[k] = roundf(b[k] * m + (tier if b[k] > 0 else 0))
			for k in ["block", "crit", "speed"]:
				if b.has(k):
					d[k] = b[k]
			var nm: String = b["name"]
			if tier > 0:
				nm = TIERS[tier] + "-" + nm
			var affs: PackedStringArray = parts[2].split("+") if parts.size() > 2 else PackedStringArray()
			var anames := []
			for a in affs:
				if not AFFIXES.has(a):
					continue
				var ad: Dictionary = AFFIXES[a]
				anames.append(ad["name"])
				for k in ad:
					if k == "name" or k == "ng":
						continue
					if k == "proc":
						d["proc"] = ad["proc"]
						continue
					var v: float = ad[k]
					if k in ["atk", "bow", "def", "spell", "hp", "mana"]:
						v = roundf(v * (1.0 + tier * 0.7))
					d[k] = d.get(k, 0.0) + v
			if not anames.is_empty():
				nm += " " + " und ".join(anames)
			# crafted quality "qNN": stats scale 75 %..125 %
			if parts.size() > 3 and parts[3].begins_with("q"):
				var q := clampi(int(parts[3].substr(1)), 0, 100)
				var qm := 0.75 + 0.5 * q / 100.0
				for k in ["atk", "bow", "def", "hp", "mana", "spell"]:
					if d.has(k):
						d[k] = roundf(float(d[k]) * qm)
				d["quality"] = q
				nm = ("Meisterhaftes " if q >= 90 else ("Feines " if q >= 65 else ("Grobes " if q < 25 else ""))) + nm
			d["name"] = nm
			d["rarity"] = anames.size()
			d["price"] = int(b["price"] * pow(m, 1.5) * (1.0 + 0.7 * anames.size()))
	_cache[id] = d
	return d


static func _legendary(id: String) -> Dictionary:
	var parts := id.split(":")
	if parts.size() < 2 or not LEGENDARIES.has(parts[1]):
		return {}
	var L: Dictionary = LEGENDARIES[parts[1]]
	var lvl := clampi(int(parts[2]) if parts.size() > 2 else 1, 1, 40)
	var tier := clampi(tier_for_level(lvl) + 1, 0, TIERS.size() - 1)
	var d := {}
	if str(L["base"]) != "":
		d = def("%s:%d" % [L["base"], tier]).duplicate()
		var mult: float = L["mult"]
		for k in ["atk", "bow", "def", "hp", "mana", "spell"]:
			if d.has(k):
				d[k] = roundf(float(d[k]) * mult + 2.0)
	else:
		d = {"slot": L["slot"], "tier": tier}
		for k in L["stats"]:
			d[k] = roundf(float(L["stats"][k]) * (3.0 + 0.8 * lvl))
	var ex: Dictionary = L["extra"]
	var scale := 1.0 + lvl * 0.08
	for k in ex:
		if k in ["proc"]:
			d[k] = ex[k]
		elif k in ["hp", "mana", "spell", "atk", "bow", "def"]:
			d[k] = float(d.get(k, 0.0)) + roundf(float(ex[k]) * scale)
		else:
			d[k] = float(d.get(k, 0.0)) + float(ex[k])
	d["name"] = L["name"]
	d["rarity"] = 4
	d["legendary"] = true
	d["level"] = lvl
	d["price"] = 2000 + 400 * lvl
	return d


## A boss drop roll: legendary with chance `chance`, matching the boss level.
static func roll_legendary(level: int, chance: float) -> String:
	if randf() >= chance:
		return ""
	var keys := LEGENDARIES.keys()
	return "leg:%s:%d:s_._" % [keys[randi() % keys.size()], clampi(level, 1, 40)]


## Stat range of a crafted item: {stat: [min, max]}
static func craft_range(id: String) -> Dictionary:
	var lo := def(_with_q(id, 0))
	var hi := def(_with_q(id, 100))
	var out := {}
	for k in ["atk", "bow", "def", "hp", "mana", "spell"]:
		if lo.has(k) or hi.has(k):
			out[k] = [int(lo.get(k, 0)), int(hi.get(k, 0))]
	return out


static func _with_q(id: String, q: int) -> String:
	var parts := id.split(":")
	while parts.size() < 3:
		parts.append("0" if parts.size() == 1 else "")
	return "%s:%s:%s:q%d" % [parts[0], parts[1], parts[2], q]


static func is_gear(id: String) -> bool:
	return not def(id).is_empty()


static func base_of(id: String) -> String:
	return str(def(id).get("base", id))


static func rarity_color(id: String) -> Color:
	return RARITY_COLORS[int(def(id).get("rarity", 0))]


## Random loot appropriate for an area level (1..6).
static func tier_for_level(level: int) -> int:
	return clampi(int(float(level - 1) / 3.2), 0, TIERS.size() - 1)


static func roll_loot(level: int, elite := false) -> String:
	if randf() < (0.05 if elite else 0.008) * (1.0 + level * 0.1):
		var uk := []
		for u in UNIQUES:
			if int(UNIQUES[u].get("minlvl", 1)) <= level + 2 and not UNIQUES[u].get("faction", false):
				uk.append(u)
		return uk[randi() % uk.size()]
	var bk := BASES.keys()
	var base: String = bk[randi() % bk.size()]
	var tier := clampi(int(float(level - 1) / 3.2 + randf_range(-0.6, 0.9)), 0, TIERS.size() - 1)
	var n := 0
	var r := randf()
	if r < (0.45 if elite else 0.28):
		n = 1
	if r < (0.15 if elite else 0.06):
		n = 2
	var ak := []
	for a in AFFIXES:
		if not PROC_AFFIXES.has(a) and (not AFFIXES[a].has("ng") or Game.ng() > 0):
			ak.append(a)
	ak.shuffle()
	var affs: Array = ak.slice(0, n)
	var slot: String = BASES[base]["slot"]
	# hybrid weapons: a spell that fires on hit, rarer and only on weapons/bows
	if (slot == "waffe" or slot == "bogen") and randf() < (0.22 if elite else 0.06) * minf(1.0, level / 4.0):
		if affs.is_empty():
			affs.append(PROC_AFFIXES[randi() % PROC_AFFIXES.size()])
		else:
			affs[0] = PROC_AFFIXES[randi() % PROC_AFFIXES.size()]
	var id := base + ":" + str(tier)
	if not affs.is_empty():
		id += ":" + "+".join(affs)
	var rs := randf()
	if tier >= 1 and rs < (0.3 if elite else 0.14):
		id = with_sockets(id, ["_", "_"] if rs < (0.1 if elite else 0.03) and slot not in ["ring", "amulett"] else ["_"])
	return id


## Shop stock rises with the player's progress (every 8 unlocked regions = +1 tier).
static func shop_stock(shop_id: String, regions_open: int) -> Array:
	var bump := clampi(int((regions_open - 1) / 8), 0, 6)
	var out := []
	for id in SHOPS.get(shop_id, []):
		var sid: String = id
		if bump > 0 and not GOODS.has(sid) and not UNIQUES.has(sid):
			var parts := sid.split(":")
			var t := clampi((int(parts[1]) if parts.size() > 1 else 0) + bump, 0, TIERS.size() - 1)
			sid = parts[0] + ":" + str(t) + (":" + parts[2] if parts.size() > 2 else "")
		out.append(sid)
	return out

## What each merchant sells.
const SHOPS := {
	"smith": ["dolch", "saebel", "langschwert", "streitkolben", "kriegsaxt", "jagdbogen", "langbogen", "kettenhemd", "eisenhelm", "rundschild", "eisenschild", "panzerhandschuhe", "panzerstiefel"],
	"merchant": ["trank", "pfeile", "robe", "kapuze", "lederwams", "nietenleder", "lederkappe", "lederhandschuhe", "lederstiefel", "umhang", "amulett", "ring", "holzschild", "kampfstab", "ring_mana", "manatrank", "fackel", "angel", "zuegel"],
	# Eisenwacht (north, ice): steel + mithril
	"hild": ["trank", "pfeile", "langschwert:1", "zweihaender:1", "kriegsaxt:2", "armbrust:1", "schuppenpanzer:1", "plattenruestung:1", "visierhelm:2", "turmschild:1", "panzerhandschuhe:2", "umhang:2:baer", "ring:2:wolf"],
	# Sandhafen (desert): magic & exotic
	"omarin": ["trank", "pfeile", "zauberstab:1", "zauberstab:2", "kampfstab:2", "robe:2", "kapuze:2:eule", "amulett:2:flamme", "ring:2:eule", "saebel:2:fuchs", "kompositbogen:2", "lederstiefel:2:wind"],
	# Tannfurt (forest): bows & leather
	"elva": ["trank", "pfeile", "zuegel", "jagdbogen:1", "langbogen:2", "kompositbogen:2:falke", "nietenleder:2", "lederkappe:2", "lederhandschuhe:2:fuchs", "lederstiefel:2", "umhang:2:wind", "dolch:2:fuchs"],
	# Westmark (far west): high-end
	# v2.0 towns
	"runa": ["trank", "pfeile", "frostpfeile", "kettenhemd:3", "schuppenpanzer:3", "visierhelm:3:baer", "panzerhandschuhe:3", "panzerstiefel:3:wehr", "umhang:3:baer", "kriegsaxt:3", "langbogen:3:frost"],
	"kasimir": ["trank", "manatrank", "zauberstab:3", "kampfstab:3:flamme", "robe:3:eule", "kapuze:3", "amulett:3:flamme", "ring:3:eule", "ring_mana", "zauberstab:4:donner"],
	"berta": ["trank", "manatrank", "giftpfeile", "pfeile", "lederwams:3", "nietenleder:3", "lederstiefel:3:wind", "lederhandschuhe:3:fuchs", "dolch:3:fuchs", "umhang:3:wind"],
	"tarek": ["trank", "feuerpfeile", "langschwert:4", "zweihaender:4", "streitkolben:4", "kriegsaxt:4:glut", "armbrust:4", "plattenruestung:4", "turmschild:4", "eisenhelm:4", "panzerhandschuhe:4:wolf"],
	"jorin": ["trank", "pfeile", "angel", "zuegel", "fackel", "kompositbogen:3:falke", "nietenleder:3", "lederkappe:3", "umhang:3:wind", "ring:3:fuchs", "amulett:3:baer"],
	"reinhold": ["trank", "pfeile", "langschwert:3", "zweihaender:3", "armbrust:3", "plattenruestung:3", "visierhelm:3", "turmschild:3", "panzerstiefel:3", "amulett:3:eule", "ring:3:baer", "streitkolben:4:wolf"],
}
## Prices for consumables / materials (buy price; selling gives 40%).
const GOODS := {"essenz": 40, "trank": 25, "pfeile": 15, "holz": 5, "erz": 15, "felle": 10, "kraeuter": 8, "pilze": 12,
	"eisenpfeile": 3, "feuerpfeile": 4, "frostpfeile": 5, "giftpfeile": 4, "frostkristall": 20, "sonnenstaub": 25, "giftdruese": 15, "rissglas": 60, "spinnenseide": 18, "golemkern": 30, "chitin": 28,
	"trank_klein": 10, "manatrank": 30, "kraft": 45, "schutz": 45, "fackel": 6,
	"zuegel": 1200, "boot": 1500, "seekarte": 0, "perle": 120, "festmarke": 0, "festgut": 0, "angel": 30, "forelle": 6, "aal": 10, "eisfisch": 14, "goldkarpfen": 20, "schattenfisch": 30, "riesenhecht": 80,
	"bratfisch": 15, "aaleintopf": 30, "eissuppe": 40, "karpfen_gewuerzt": 55, "schattenmahl": 70, "festmahl": 150,
	"ruebe": 35, "kartoffel": 50, "erdbeere": 30, "tomate": 40, "mais": 60, "melone": 140, "kuerbis": 160, "kohl": 55, "frostbeere": 70, "mondblume": 240,
	"saat_ruebe": 12, "saat_kartoffel": 18, "saat_erdbeere": 30, "saat_tomate": 25, "saat_mais": 22, "saat_melone": 50, "saat_kuerbis": 55,
	"saat_kohl": 20, "saat_frostbeere": 40, "saat_mondblume": 90, "ei": 30, "milch": 50, "wolle": 70, "futter": 6,
	"gemuesesuppe": 90, "omelett": 110, "erdbeermilch": 120, "maisbrot": 140, "frosttorte": 200, "kuerbiskuchen": 260}

## Legacy loot tiers (still used by a few hand-placed chests).
const LOOT := [
	["lederkappe", "lederwams", "holzschild", "langbogen", "lederstiefel", "lederhandschuhe", "umhang"],
	["langschwert", "eisenhelm", "kettenhemd", "eisenschild", "ring_kraft", "saebel:1", "rundschild:1"],
	["kriegsaxt", "kompositbogen", "plattenruestung", "ring_mana", "ring_leben", "zweihaender:1", "visierhelm:1"],
]


static func item_name(id: String) -> String:
	if Deco.is_item(id):
		return Deco.name(id)
	if is_gem(id):
		return gem_name(id)
	var d := def(id)
	if not d.is_empty():
		return d["name"]
	return Game.ITEM_NAMES.get(id, id)


static func price(id: String) -> int:
	if is_gem(id):
		var p := id.split(":")
		return 30 * int(pow(3, clampi(int(p[2]) if p.size() > 2 else 1, 1, 3) - 1)) * (3 if id.contains("diamant") else 1)
	if Deco.is_item(id):
		return Deco.price(id)
	var d := def(id)
	if not d.is_empty():
		return int(d["price"])
	return int(GOODS.get(id, 1))


static func describe(id: String) -> String:
	var d := def(id)
	if d.is_empty():
		return ""
	var parts := []
	if d.get("atk", 0):
		parts.append("Angriff +%d" % d["atk"])
	if d.get("bow", 0):
		parts.append("Bogen +%d" % d["bow"])
	if d.get("spell", 0):
		parts.append("Magie +%d" % d["spell"])
	if d.get("def", 0):
		parts.append("Rüstung %d" % d["def"])
	if d.get("block", 0.0):
		parts.append("Block +%d%%" % roundi(d["block"] * 100.0))
	if d.get("crit", 0.0):
		parts.append("Krit +%d%%" % roundi(d["crit"] * 100.0))
	if d.get("hp", 0):
		parts.append("LP +%d" % d["hp"])
	if d.get("mana", 0):
		parts.append("Mana +%d" % d["mana"])
	if d.get("regen", 0.0):
		parts.append("Manaregen +%.1f" % d["regen"])
	if d.get("speed", 0):
		parts.append("Tempo %+d" % d["speed"])
	if d.get("leech", 0.0):
		parts.append("Lebensraub %d%%" % roundi(d["leech"] * 100.0))
	if d.get("cdr", 0.0):
		parts.append("Abklingzeit -%d%%" % roundi(d["cdr"] * 100.0))
	if d.get("luck", 0.0):
		parts.append("Beuteglück +%d%%" % roundi(d["luck"] * 100.0))
	for rk in [["res_fire", "Feuerres."], ["res_frost", "Frostres."], ["res_poison", "Giftres."], ["res_shadow", "Schattenres."], ["res_all", "Alle Res."]]:
		if d.get(rk[0], 0.0):
			parts.append("%s +%d%%" % [rk[1], roundi(float(d[rk[0]]) * 100.0)])
	if int(d.get("sockets", 0)) > 0:
		var gn := []
		for g in d.get("gems", []):
			gn.append(gem_name(g))
		var empty := int(d["sockets"]) - gn.size()
		parts.append("Sockel %d%s" % [int(d["sockets"]), (": " + ", ".join(gn)) if not gn.is_empty() else ""] + (" (%d frei)" % empty if empty > 0 and not gn.is_empty() else ""))
	if d.has("set"):
		var sd: Dictionary = SETS[d["set"]]
		parts.append("Set: %s (2: %s · 4: %s)" % [sd["name"], sd["text2"], sd["text4"]])
	if d.has("proc"):
		parts.append("%d%% %s bei Treffer" % [roundi(float(d.get("chance", AFFIXES.get(_proc_affix(str(d["proc"])), {}).get("chance", 0.3))) * 100.0), Game.SPELLS[d["proc"]]["name"]])
	return ", ".join(parts)


static func _proc_affix(spell: String) -> String:
	for a in PROC_AFFIXES:
		if AFFIXES[a]["proc"] == spell:
			return a
	return ""


## Chance that the item's on-hit spell fires.
static func proc_chance(id: String) -> float:
	var d := def(id)
	if not d.has("proc"):
		return 0.0
	if d.has("chance"):
		return float(d["chance"])
	return float(AFFIXES[_proc_affix(str(d["proc"]))]["chance"])
