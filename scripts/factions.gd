class_name Factions
extends RefCounted
## Reputation with the four factions of Aetheria. The Kult des Abgrunds is the enemy.

const ORDER := ["garde", "zirkel", "liga", "waldhueter"]
const DATA := {
	"garde": {"name": "Königsgarde", "col": Color("e0b060"), "perk": "+3 Rüstung und +5 Leben je Rang",
		"reward": "garde_umhang", "desc": "Die Schwerter des verlorenen Königs. Sie zahlen für Jagden und Kopfgelder."},
	"zirkel": {"name": "Arkaner Zirkel", "col": Color("b080ff"), "perk": "+4 % Zauberkraft und +6 Mana je Rang",
		"reward": "zirkel_ring", "desc": "Gelehrte, die die Risse erforschen. Sie zahlen für Erkundungen und geschlossene Risse."},
	"liga": {"name": "Händlerliga", "col": Color("ffd860"), "perk": "5 % günstiger kaufen und teurer verkaufen je Rang",
		"reward": "liga_amulett", "desc": "Kaufleute aller Städte. Sie zahlen für Lieferungen."},
	"waldhueter": {"name": "Waldhüter", "col": Color("80d070"), "perk": "+4 % Bogenschaden und +5 Heilung je Rang",
		"reward": "waldhueter_bogen", "desc": "Hüter der Wildnis. Sie zahlen für Eskorten und erlegte Bestien."},
}
const RANKS := ["Fremder", "Bekannt", "Geachtet", "Geehrt", "Erhaben"]
const RANK_AT := [0, 100, 300, 700, 1500]
## quest giver name -> faction
const GIVER := {"Königsgarde": "garde", "Arkaner Zirkel": "zirkel", "Händlerliga": "liga", "Waldhüter": "waldhueter"}
const REWARD_PRICE := 1500


static func rep(f: String) -> int:
	return int(Game.flags.get("rep_" + f, 0))


static func rank(f: String) -> int:
	var r := rep(f)
	var k := 0
	for i in RANK_AT.size():
		if r >= RANK_AT[i]:
			k = i
	return k


static func add(f: String, n: int) -> void:
	if not DATA.has(f) or n <= 0:
		return
	var before := rank(f)
	Game.flags["rep_" + f] = rep(f) + n
	var after := rank(f)
	if after > before:
		Game.toast.emit("%s: Du bist jetzt „%s“!" % [DATA[f]["name"], RANKS[after]], DATA[f]["col"])
		Game.play_sfx("victory", 0.0)
		if after == 3:
			Game.toast.emit("Neue Belohnung im Menü unter Ruf!", Color("ffe080"))


static func next_at(f: String) -> int:
	var k := rank(f)
	return RANK_AT[k + 1] if k + 1 < RANK_AT.size() else -1


## Best title over all factions, e.g. "Geehrt der Königsgarde".
static func title() -> String:
	var best := ""
	var bk := 0
	for f in ORDER:
		if rank(f) > bk:
			bk = rank(f)
			best = f
	if best == "":
		return "Wanderer"
	return "%s (%s)" % [RANKS[bk], DATA[best]["name"]]
