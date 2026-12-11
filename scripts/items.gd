class_name Items
extends RefCounted
## Equipment database. Stats: atk (melee), bow, def, block, hp, mana, regen.

const SLOTS := ["waffe", "bogen", "ruestung", "helm", "schild", "ring"]
const SLOT_NAMES := {"waffe": "Waffe", "bogen": "Bogen", "ruestung": "Rüstung", "helm": "Helm", "schild": "Schild", "ring": "Ring"}

const DB := {
	"kurzschwert": {"name": "Kurzschwert", "slot": "waffe", "atk": 0, "price": 20},
	"langschwert": {"name": "Langschwert", "slot": "waffe", "atk": 3, "price": 120},
	"kriegsaxt": {"name": "Kriegsaxt", "slot": "waffe", "atk": 6, "price": 260},
	"runenklinge": {"name": "Runenklinge", "slot": "waffe", "atk": 10, "price": 600},
	"kurzbogen": {"name": "Kurzbogen", "slot": "bogen", "bow": 0, "price": 20},
	"langbogen": {"name": "Langbogen", "slot": "bogen", "bow": 3, "price": 150},
	"kompositbogen": {"name": "Kompositbogen", "slot": "bogen", "bow": 6, "price": 300},
	"lederwams": {"name": "Lederwams", "slot": "ruestung", "def": 2, "price": 60},
	"kettenhemd": {"name": "Kettenhemd", "slot": "ruestung", "def": 5, "price": 220},
	"plattenruestung": {"name": "Plattenrüstung", "slot": "ruestung", "def": 9, "price": 480},
	"lederkappe": {"name": "Lederkappe", "slot": "helm", "def": 1, "price": 30},
	"eisenhelm": {"name": "Eisenhelm", "slot": "helm", "def": 3, "price": 110},
	"holzschild": {"name": "Holzschild", "slot": "schild", "def": 1, "block": 0.05, "price": 50},
	"eisenschild": {"name": "Eisenschild", "slot": "schild", "def": 3, "block": 0.10, "price": 180},
	"ring_kraft": {"name": "Ring der Kraft", "slot": "ring", "atk": 2, "price": 200},
	"ring_mana": {"name": "Ring des Mondes", "slot": "ring", "mana": 15, "regen": 1.5, "price": 250},
	"ring_leben": {"name": "Ring des Lebens", "slot": "ring", "hp": 20, "price": 300},
}

## What each merchant sells.
const SHOPS := {
	"smith": ["langschwert", "kriegsaxt", "langbogen", "kompositbogen", "kettenhemd", "plattenruestung", "eisenhelm", "eisenschild"],
	"merchant": ["trank", "pfeile", "lederwams", "lederkappe", "holzschild", "ring_mana"],
}
## Prices for consumables / materials (buy price; selling gives 40%).
const GOODS := {"trank": 25, "pfeile": 15, "holz": 5, "erz": 15, "felle": 10, "kraeuter": 8, "pilze": 12}

## Random loot by tier.
const LOOT := [
	["lederkappe", "lederwams", "holzschild", "langbogen"],
	["langschwert", "eisenhelm", "kettenhemd", "eisenschild", "ring_kraft"],
	["kriegsaxt", "kompositbogen", "plattenruestung", "ring_mana", "ring_leben"],
]


static func is_gear(id: String) -> bool:
	return DB.has(id)


static func item_name(id: String) -> String:
	if DB.has(id):
		return DB[id]["name"]
	return Game.ITEM_NAMES.get(id, id)


static func price(id: String) -> int:
	if DB.has(id):
		return int(DB[id]["price"])
	return int(GOODS.get(id, 1))


static func describe(id: String) -> String:
	if not DB.has(id):
		return ""
	var d: Dictionary = DB[id]
	var parts := []
	if d.get("atk", 0):
		parts.append("Angriff +%d" % d["atk"])
	if d.get("bow", 0):
		parts.append("Bogen +%d" % d["bow"])
	if d.get("def", 0):
		parts.append("Rüstung %d" % d["def"])
	if d.get("block", 0.0):
		parts.append("Block +%d%%" % roundi(d["block"] * 100.0))
	if d.get("hp", 0):
		parts.append("LP +%d" % d["hp"])
	if d.get("mana", 0):
		parts.append("Mana +%d" % d["mana"])
	return ", ".join(parts)
