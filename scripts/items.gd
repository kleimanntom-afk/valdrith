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

const TIERS := ["", "Stahl", "Mithril", "Runen", "Drachen", "Sternen"]
const TIER_MULT := [1.0, 1.6, 2.3, 3.1, 4.0, 5.0]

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
}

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
}

const RARITY_COLORS := [Color("e8e8e8"), Color("70a8ff"), Color("ffd860"), Color("ff9a3a")]

static var _cache := {}


static func def(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var d := {}
	if UNIQUES.has(id):
		d = UNIQUES[id].duplicate()
		d["rarity"] = 3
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
					if k == "name":
						continue
					var v: float = ad[k]
					if k in ["atk", "bow", "def", "spell", "hp", "mana"]:
						v = roundf(v * (1.0 + tier * 0.7))
					d[k] = d.get(k, 0.0) + v
			if not anames.is_empty():
				nm += " " + " und ".join(anames)
			d["name"] = nm
			d["rarity"] = anames.size()
			d["price"] = int(b["price"] * pow(m, 1.5) * (1.0 + 0.7 * anames.size()))
	_cache[id] = d
	return d


static func is_gear(id: String) -> bool:
	return not def(id).is_empty()


static func base_of(id: String) -> String:
	return str(def(id).get("base", id))


static func rarity_color(id: String) -> Color:
	return RARITY_COLORS[int(def(id).get("rarity", 0))]


## Random loot appropriate for an area level (1..6).
static func roll_loot(level: int, elite := false) -> String:
	if randf() < (0.06 if elite else 0.015) * level:
		var uk := UNIQUES.keys()
		return uk[randi() % uk.size()]
	var bk := BASES.keys()
	var base: String = bk[randi() % bk.size()]
	var tier := clampi(int((level - 1) * 0.8 + randf_range(-0.6, 1.2)), 0, TIERS.size() - 1)
	var n := 0
	var r := randf()
	if r < (0.45 if elite else 0.28):
		n = 1
	if r < (0.15 if elite else 0.06):
		n = 2
	var ak := AFFIXES.keys()
	ak.shuffle()
	var id := base + ":" + str(tier)
	if n > 0:
		id += ":" + "+".join(ak.slice(0, n))
	return id

## What each merchant sells.
const SHOPS := {
	"smith": ["dolch", "saebel", "langschwert", "streitkolben", "kriegsaxt", "jagdbogen", "langbogen", "kettenhemd", "eisenhelm", "rundschild", "eisenschild", "panzerhandschuhe", "panzerstiefel"],
	"merchant": ["trank", "pfeile", "robe", "kapuze", "lederwams", "nietenleder", "lederkappe", "lederhandschuhe", "lederstiefel", "umhang", "amulett", "ring", "holzschild", "kampfstab", "ring_mana"],
	# Eisenwacht (north, ice): steel + mithril
	"hild": ["trank", "pfeile", "langschwert:1", "zweihaender:1", "kriegsaxt:2", "armbrust:1", "schuppenpanzer:1", "plattenruestung:1", "visierhelm:2", "turmschild:1", "panzerhandschuhe:2", "umhang:2:baer", "ring:2:wolf"],
	# Sandhafen (desert): magic & exotic
	"omarin": ["trank", "pfeile", "zauberstab:1", "zauberstab:2", "kampfstab:2", "robe:2", "kapuze:2:eule", "amulett:2:flamme", "ring:2:eule", "saebel:2:fuchs", "kompositbogen:2", "lederstiefel:2:wind"],
	# Tannfurt (forest): bows & leather
	"elva": ["trank", "pfeile", "jagdbogen:1", "langbogen:2", "kompositbogen:2:falke", "nietenleder:2", "lederkappe:2", "lederhandschuhe:2:fuchs", "lederstiefel:2", "umhang:2:wind", "dolch:2:fuchs"],
	# Westmark (far west): high-end
	"reinhold": ["trank", "pfeile", "langschwert:3", "zweihaender:3", "armbrust:3", "plattenruestung:3", "visierhelm:3", "turmschild:3", "panzerstiefel:3", "amulett:3:eule", "ring:3:baer", "streitkolben:4:wolf"],
}
## Prices for consumables / materials (buy price; selling gives 40%).
const GOODS := {"essenz": 40, "trank": 25, "pfeile": 15, "holz": 5, "erz": 15, "felle": 10, "kraeuter": 8, "pilze": 12}

## Legacy loot tiers (still used by a few hand-placed chests).
const LOOT := [
	["lederkappe", "lederwams", "holzschild", "langbogen", "lederstiefel", "lederhandschuhe", "umhang"],
	["langschwert", "eisenhelm", "kettenhemd", "eisenschild", "ring_kraft", "saebel:1", "rundschild:1"],
	["kriegsaxt", "kompositbogen", "plattenruestung", "ring_mana", "ring_leben", "zweihaender:1", "visierhelm:1"],
]


static func item_name(id: String) -> String:
	var d := def(id)
	if not d.is_empty():
		return d["name"]
	return Game.ITEM_NAMES.get(id, id)


static func price(id: String) -> int:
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
	return ", ".join(parts)
