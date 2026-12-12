class_name Story
extends RefCounted
## Story, chapters, rift guardians and region quests (lore after Tom's "Aetheria" design).

const CHAPTERS := [
	{"title": "Kapitel I – Die Risse erwachen", "lines": [
		"Vor Zeitaltern schuf das Weltenherz die Welt Aetheria aus der Leere. Es war die Quelle aller Magie.",
		"Dann kam die Große Zersplitterung. Das Herz zerbrach, die Magie wurde wild, Reiche fielen.",
		"Jetzt reißen überall Risse auf. Violette Schleier aus Leere-Licht legen sich um die Täler von Valdrith.",
		"Nur wer den Riss eines Gebiets schließt, löst seine Schleier. Beginne im Hollerbrunner Tal."]},
	{"title": "Kapitel II – Verlorene Städte", "lines": [
		"Hinter den Schleiern liegen die Ruinen der alten Städte. Die Königsgarde hält Westmark nur mit Mühe.",
		"Hauptmann Reinhold sucht Freiwillige: Wer die Risse schließt, gibt den Menschen ihre Straßen zurück."]},
	{"title": "Kapitel III – Krieg der Fraktionen", "lines": [
		"In der Frostmark streiten der Arkane Zirkel und der Kult des Abgrunds um die Splitter.",
		"Der Zirkel will das Weltenherz heilen. Der Kult will es endgültig zerbrechen und die Leere hereinlassen."]},
	{"title": "Kapitel IV – Rückkehr der Erstgeborenen", "lines": [
		"Die Erstgeborenen, uralte Wesen, die einst Magie und Wirklichkeit verstanden, sind zurück.",
		"Doch die Risse haben sie verändert. Die Waldhüter von Tannfurt fürchten, dass sie die Leere selbst anbeten."]},
	{"title": "Kapitel V – Das Weltenherz", "lines": [
		"Omarin von der Händlerliga hat alte Karten gefunden: Die Splitter rufen einander.",
		"Wer alle fünf vereint, kann das Weltenherz neu schmieden. Oder es für immer vernichten."]},
	{"title": "Kapitel VI – Jenseits der Wirklichkeit", "lines": [
		"Die Wahrheit liegt offen: Das Weltenherz zerbrach durch Verrat. Ein Erstgeborener wollte seine Macht allein.",
		"Man nennt ihn heute den Schattenkönig. Seine Zitadelle steht dort, wo der Urriss klafft."]},
]

## Rift guardian per region: [name, body ("boss"/"witch"), tint]
const GUARDIANS := [
	["Grauzahn, der Rissling", "boss", Color(0.85, 0.8, 1.0)],
	["Vargrim, der Waldtyrann", "boss", Color(0.7, 1.0, 0.65)],
	["Sirra, die Dornenweberin", "witch", Color(0.8, 1.1, 0.6)],
	["Brakkus, der Moosriese", "boss", Color(0.6, 0.9, 0.55)],
	["Die Nebelmutter", "witch", Color(0.7, 0.95, 0.9)],
	["Morwen, die Sumpfhexe", "witch", Color(0.55, 0.8, 0.5)],
	["Varek, der gefallene Hauptmann", "boss", Color(0.9, 0.85, 0.75)],
	["Die Aschenwitwe", "witch", Color(0.6, 0.55, 0.6)],
	["Gorrak, der Hügelbrecher", "boss", Color(1.0, 0.8, 0.6)],
	["Ilsa, die Verlorene", "witch", Color(0.8, 0.8, 1.1)],
	["Frostfang", "boss", Color(0.7, 0.9, 1.3)],
	["Die Weiße Seherin", "witch", Color(0.9, 0.95, 1.3)],
	["Thrym, der Eisriese", "boss", Color(0.6, 0.85, 1.3)],
	["Magister Corvin, der Abtrünnige", "witch", Color(0.75, 0.6, 1.2)],
	["Hroldar, Kultführer des Abgrunds", "boss", Color(0.6, 0.45, 0.8)],
	["Die Krötenkönigin", "witch", Color(0.6, 1.0, 0.5)],
	["Eldrion, der Erste Jäger", "boss", Color(1.0, 0.95, 0.7)],
	["Nymara, die Erstgeborene", "witch", Color(1.1, 0.9, 1.2)],
	["Kael, der Splitterwächter", "boss", Color(0.7, 0.9, 1.2)],
	["Ossira, die Zeitweberin", "witch", Color(1.2, 1.1, 0.7)],
	["Faolan, Hüter des Hains", "boss", Color(0.7, 1.1, 0.7)],
	["Sethra, die Dünenwandlerin", "witch", Color(1.25, 1.0, 0.6)],
	["Kommandant Ashkar", "boss", Color(1.1, 0.75, 0.55)],
	["Lyria, die Lichtlose", "witch", Color(0.5, 0.45, 0.7)],
	["Der Namenlose Ritter", "boss", Color(0.55, 0.55, 0.65)],
	["Die Stimme Umbras", "witch", Color(0.5, 0.4, 0.8)],
	["Glutherz, der Flammenfürst", "boss", Color(1.3, 0.7, 0.4)],
	["Azhul, der Sonnenfresser", "boss", Color(1.3, 1.0, 0.5)],
	["Ymira, die Sturmkönigin", "witch", Color(0.7, 0.9, 1.3)],
	["Der Wächter der Leere", "boss", Color(0.45, 0.35, 0.75)],
]

## Extra requirements before a region's rift can be closed: flag -> hint
const RIFT_REQ := {
	4: [["boss_dead", "Besiege Morgrath in der Gruft von Morvenhall"], ["boss2_dead", "Besiege Ulgra im Versunkenen Tempel"]],
	21: [["boss4_dead", "Besiege Zirra im Grab der Sandkönigin"]],
	28: [["boss3_dead", "Besiege Kaldor im Frostthron"]],
	29: [["boss5_dead", "Besiege den Schattenkönig in der Schattenzitadelle"]],
}

const RIFT_LINES := [
	"Der Riss schließt sich mit einem Donnerschlag. Die Luft wird still.",
	"Das Leere-Licht erlischt. Irgendwo hinter dir löst sich ein Schleier auf.",
	"Die Ränder des Risses glühen ein letztes Mal und fallen in sich zusammen.",
	"Der Boden bebt, dann ist der Riss fort. Nur ein Splitter Rissglas bleibt zurück.",
]

const BIOME_ENEMIES := {
	"meadow": ["slime", "wolf", "bat"], "forest": ["wolf", "slime", "bat"], "snow": ["wolf", "skeleton"],
	"desert": ["skeleton", "slime"], "moor": ["toad", "wisp", "slime"], "shadow": ["skeleton", "wisp", "wolf"],
}
const BIOME_GOODS := {
	"meadow": [["holz", "holzfaellen"], ["kraeuter", "heilkunde"], ["felle", "handwerk"]],
	"forest": [["holz", "holzfaellen"], ["felle", "handwerk"], ["kraeuter", "heilkunde"]],
	"snow": [["frostkristall", "magie"], ["golemkern", "schmieden"], ["felle", "handwerk"]],
	"desert": [["sonnenstaub", "magie"], ["chitin", "handwerk"], ["essenz", "schmieden"]],
	"moor": [["pilze", "heilkunde"], ["giftdruese", "handwerk"], ["spinnenseide", "handwerk"]],
	"shadow": [["rissglas", "magie"], ["essenz", "schmieden"], ["erz", "bergbau"]],
}
## Monster families per region: [kind, variant, weight]
static func region_monsters(k: int, biome: String) -> Array:
	match biome:
		"snow":
			return [["wolf", "frost", 3], ["skeleton", "frost", 2], ["golem", "frost", 1 + k / 12]]
		"desert":
			return [["scorpion", "", 3], ["skeleton", "sand", 2], ["slime", "sand", 1], ["golem", "sand", 1]]
		"moor":
			return [["toad", "", 3], ["wisp", "", 2], ["spider", "", 2], ["slime", "", 1]]
		"shadow":
			return [["shade", "", 3], ["skeleton", "schatten", 2], ["wolf", "schatten", 2], ["golem", "schatten", 1]]
	if k <= 1:
		return [["slime", "", 3], ["wolf", "", 2], ["bat", "", 1]]
	if k <= 3:
		return [["slime", "", 2], ["wolf", "", 2], ["spider", "", 2], ["bat", "", 1]]
	if k <= 9:
		return [["wolf", "", 2], ["spider", "", 2], ["bat", "", 1], ["bear", "", 1 + k / 7]]
	return [["bear", "", 2], ["spider", "", 2], ["golem", "", 2], ["wolf", "riss", 1], ["shade", "", k / 20]]


const KIND_NAMES := {"slime": "Schleime", "wolf": "Wölfe", "bat": "Flatterer", "skeleton": "Gerippe", "toad": "Moorkröten", "wisp": "Irrlichter",
	"spider": "Höhlenspinnen", "golem": "Steingolems", "scorpion": "Glutskorpione", "bear": "Grizzlys", "shade": "Schemen"}
const GOOD_NAMES := {"holz": "Holz", "kraeuter": "Kräuter", "felle": "Felle", "frostkristall": "Frostkristalle", "erz": "Erz",
	"sonnenstaub": "Sonnenstaub", "essenz": "Magische Essenz", "pilze": "Moorpilze", "giftdruese": "Giftdrüsen", "rissglas": "Rissglas",
	"spinnenseide": "Spinnenseide", "golemkern": "Golemkerne", "chitin": "Chitinplatten"}
const COMBAT := ["schwert", "bogen", "magie"]


## Three quests per region. Deterministic so they survive saving.
static func quests(k: int, reg: Dictionary, dungeon: Array) -> Array:
	var biome: String = reg["biome"]
	var lvl: int = int(reg["level"])
	var out := []
	var fam := region_monsters(k, biome)
	var kind: String = fam[k % fam.size()][0]
	var n := 6 + k / 3
	out.append({"type": "kill", "target": kind, "n": n, "giver": "Königsgarde",
		"title": "Jagd: %d %s" % [n, KIND_NAMES[kind]],
		"text": "Die Königsgarde bittet: Erlege %d %s in %s." % [n, KIND_NAMES[kind], reg["name"]],
		"gold": 15 * lvl + 10, "skill": COMBAT[k % 3], "xp": 1.2 + lvl * 0.05, "item": k % 2 == 1})
	var goods: Array = BIOME_GOODS.get(biome, BIOME_GOODS["meadow"])
	var g: Array = goods[k % goods.size()]
	var gn := 4 + k / 4
	if g[0] in ["essenz", "rissglas", "golemkern"]:
		gn = 2 + k / 10
	out.append({"type": "collect", "target": g[0], "n": gn, "giver": "Händlerliga",
		"title": "Lieferung: %d %s" % [gn, GOOD_NAMES[g[0]]],
		"text": "Die Händlerliga zahlt gut für %d %s." % [gn, GOOD_NAMES[g[0]]],
		"gold": 25 * lvl + 20, "skill": g[1], "xp": 1.5 + lvl * 0.05, "item": false})
	if not dungeon.is_empty():
		out.append({"type": "dungeon", "target": dungeon[0], "n": 1, "giver": "Arkaner Zirkel",
			"title": "Erkundung: %s" % dungeon[1],
			"text": "Der Arkane Zirkel will wissen, was in %s lauert. Öffne dort eine Truhe." % dungeon[1],
			"gold": 30 * lvl, "skill": ["parieren", "zaehigkeit"][k % 2], "xp": 2.0 + lvl * 0.05, "item": true})
	else:
		out.append({"type": "elite", "target": "", "n": 1 + k / 12, "giver": "Waldhüter",
			"title": "Bedrohung: Elite-Gegner",
			"text": "Die Waldhüter melden eine Bestie in %s. Besiege %d Elite-Gegner dort." % [reg["name"], 1 + k / 12],
			"gold": 30 * lvl, "skill": ["parieren", "zaehigkeit"][k % 2], "xp": 2.0 + lvl * 0.05, "item": true})
	return out
