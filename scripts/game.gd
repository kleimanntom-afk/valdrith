extends Node
## Global game state: skills, inventory, flags, saving and audio.

signal skill_gained(skill: String, amount: float, value: float)
signal toast(text: String, color: Color)

const SKILL_ORDER := ["schwert", "bogen", "magie", "parieren", "heilkunde", "zaehigkeit",
	"handwerk", "schmieden", "holzfaellen", "bergbau", "angeln", "kochen", "tierkunde", "landwirtschaft"]
const SKILL_NAMES := {
	"schwert": "Schwertkampf", "bogen": "Bogenschießen", "magie": "Magie",
	"parieren": "Parieren", "heilkunde": "Heilkunde", "zaehigkeit": "Zähigkeit",
	"handwerk": "Handwerk", "schmieden": "Schmiedekunst", "holzfaellen": "Holzfällen", "bergbau": "Bergbau",
	"angeln": "Angeln", "kochen": "Kochen", "tierkunde": "Tierkunde", "landwirtschaft": "Landwirtschaft",
}
const ITEM_NAMES := {
	"gold": "Gold", "holz": "Holz", "kraeuter": "Kräuter", "erz": "Erz",
	"pfeile": "Pfeile", "trank": "Heiltränke", "schluessel": "Schlüssel", "splitter": "Weltenherz-Splitter", "pilze": "Moorpilze", "felle": "Felle", "essenz": "Magische Essenz",
	"eisenpfeile": "Eisenpfeile", "feuerpfeile": "Feuerpfeile", "frostpfeile": "Frostpfeile", "giftpfeile": "Giftpfeile",
	"frostkristall": "Frostkristall", "sonnenstaub": "Sonnenstaub", "giftdruese": "Giftdrüse", "rissglas": "Rissglas",
	"spinnenseide": "Spinnenseide", "golemkern": "Golemkern", "chitin": "Chitinplatte",
	"trank_klein": "Kleine Heiltränke", "manatrank": "Manatränke", "kraft": "Stärketränke", "schutz": "Schutztränke", "fackel": "Fackeln",
	"zuegel": "Reitwolf-Zügel", "angel": "Angel", "forelle": "Forelle", "aal": "Moor-Aal", "eisfisch": "Eisfisch", "goldkarpfen": "Goldkarpfen",
	"schattenfisch": "Schattenfisch", "riesenhecht": "Riesenhecht", "boot": "Segelboot", "seekarte": "Salzherz' Seekarte", "perle": "Meeresperle", "festmarke": "Festmarken", "festgut": "Festgut",
	"bratfisch": "Gebratene Forelle", "aaleintopf": "Aal-Eintopf", "eissuppe": "Eisfisch-Suppe",
	"karpfen_gewuerzt": "Gewürzter Goldkarpfen", "schattenmahl": "Schattenfisch-Ragout", "festmahl": "Hecht-Festmahl",
	"ruebe": "Rübe", "kartoffel": "Kartoffel", "erdbeere": "Erdbeere", "tomate": "Tomate", "mais": "Mais", "melone": "Melone",
	"kuerbis": "Kürbis", "kohl": "Kohlkopf", "frostbeere": "Frostbeere", "mondblume": "Mondblume",
	"saat_ruebe": "Rübensaat", "saat_kartoffel": "Saatkartoffeln", "saat_erdbeere": "Erdbeersaat", "saat_tomate": "Tomatensaat",
	"saat_mais": "Maissaat", "saat_melone": "Melonensaat", "saat_kuerbis": "Kürbissaat", "saat_kohl": "Kohlsaat",
	"saat_frostbeere": "Frostbeerensaat", "saat_mondblume": "Mondblumensamen",
	"ei": "Ei", "milch": "Milch", "wolle": "Wolle", "futter": "Tierfutter",
	"gemuesesuppe": "Gemüsesuppe", "omelett": "Kräuter-Omelett", "kuerbiskuchen": "Kürbiskuchen", "erdbeermilch": "Erdbeermilch",
	"maisbrot": "Maisbrot", "frosttorte": "Frostbeerentorte",
}
## Meals: buff key, duration and description. Only one meal works at a time.
const MEALS := {
	"bratfisch": ["m_leben", 300.0, "Regeneriert 5 Minuten lang Leben."],
	"aaleintopf": ["m_kraft", 300.0, "Nahkampf und Bogen +12 %% für 5 Minuten."],
	"eissuppe": ["m_geist", 300.0, "Zauberkraft +12 %% und Manaregeneration für 5 Minuten."],
	"karpfen_gewuerzt": ["m_jaeger", 300.0, "Tempo +8 %% und Bogen +10 %% für 5 Minuten."],
	"schattenmahl": ["m_schatten", 300.0, "Erlittener Schaden -12 %% für 5 Minuten."],
	"festmahl": ["m_fest", 600.0, "Leben-Regeneration, Schaden +8 %% und Schaden -8 %% für 10 Minuten."],
	"gemuesesuppe": ["m_leben", 600.0, "Regeneriert 10 Minuten lang Leben."],
	"omelett": ["m_kraft", 480.0, "Nahkampf und Bogen +12 %% für 8 Minuten."],
	"erdbeermilch": ["m_geist", 480.0, "Zauberkraft +12 %% und Manaregeneration für 8 Minuten."],
	"maisbrot": ["m_jaeger", 480.0, "Tempo +8 %% und Bogen +10 %% für 8 Minuten."],
	"frosttorte": ["m_schatten", 600.0, "Erlittener Schaden -12 %% für 10 Minuten."],
	"kuerbiskuchen": ["m_fest", 900.0, "Leben-Regeneration, Schaden +8 %% und Schaden -8 %% für 15 Minuten."],
}
const MEAL_NAMES := {"m_leben": "Sattheit", "m_kraft": "Kraftmahl", "m_geist": "Geistmahl", "m_jaeger": "Jägermahl", "m_schatten": "Schattenmahl", "m_fest": "Festmahl"}
## Fish per biome (the rare Riesenhecht can bite everywhere).
const FISH := {"meadow": "forelle", "forest": "forelle", "moor": "aal", "snow": "eisfisch", "desert": "goldkarpfen", "shadow": "schattenfisch"}
## Consumables that can be used from the inventory: id -> description
const USABLE := {
	"trank": "Heilt viel Leben.", "trank_klein": "Heilt etwas Leben.", "manatrank": "Füllt dein Mana auf.",
	"kraft": "Nahkampf und Bogen +25 %% für 90 Sekunden.", "schutz": "Erlittener Schaden -25 %% für 90 Sekunden.",
	"fackel": "Erhellt die Umgebung für 3 Minuten (Nacht und Dungeons).",
	"bratfisch": "Regeneriert 5 Minuten lang Leben.", "aaleintopf": "Nahkampf und Bogen +12 %% für 5 Minuten.",
	"eissuppe": "Zauberkraft +12 %% und Manaregeneration für 5 Minuten.", "karpfen_gewuerzt": "Tempo +8 %% und Bogen +10 %% für 5 Minuten.",
	"schattenmahl": "Erlittener Schaden -12 %% für 5 Minuten.", "festmahl": "Leben-Regeneration, Schaden +8 %% und -8 %% erlittener Schaden für 10 Minuten.",
}
const STATION_NAMES := {"bench": "Werkbank", "anvil": "Amboss", "brew": "Braufass", "fire": "Feuerstelle", "": "Überall"}
var buffs := {}

## Crafting tiers: every tier needs the material of a later region's monsters.
const TIER_MATERIAL := ["", "erz", "spinnenseide", "frostkristall", "golemkern", "chitin", "sonnenstaub", "rissglas", "rissglas", "rissglas"]
const TIER_CRAFT := [
	["langschwert", "schmieden", "erz"], ["kriegsaxt", "schmieden", "erz"], ["plattenruestung", "schmieden", "erz"],
	["visierhelm", "schmieden", "erz"], ["turmschild", "schmieden", "erz"], ["panzerstiefel", "schmieden", "erz"],
	["langbogen", "handwerk", "holz"], ["nietenleder", "handwerk", "felle"], ["umhang", "handwerk", "felle"],
	["zauberstab", "handwerk", "holz"], ["robe", "handwerk", "felle"],
]
var recipes: Array = []


func _build_recipes() -> void:
	recipes = []
	for r in RECIPES:
		var rr: Dictionary = r.duplicate()
		if not rr.has("station"):
			rr["station"] = "anvil" if rr["skill"] == "schmieden" else "bench"
		recipes.append(rr)
	for t in range(1, 10):
		for tc in TIER_CRAFT:
			var cost := {tc[2]: 4 + 3 * t}
			var tm: String = TIER_MATERIAL[t]
			if tm != tc[2]:
				cost[tm] = 1 + t / 2 if tm != "rissglas" else t - 5
			if t >= 4:
				cost["essenz"] = t - 2
			recipes.append({"id": "%s:%d" % [tc[0], t], "name": Items.item_name("%s:%d" % [tc[0], t]), "skill": tc[1],
				"cost": cost, "min": 8.0 + 10.0 * t, "tier": t, "station": "anvil" if tc[1] == "schmieden" else "bench"})
	# gem cutting: three gems of one grade make one of the next
	for gt in Items.GEMS:
		for g in [1, 2]:
			recipes.append({"id": "gem:%s:%d" % [gt, g + 1], "name": "%s schleifen" % Items.gem_name("gem:%s:%d" % [gt, g + 1]),
				"skill": "handwerk", "cost": {"gem:%s:%d" % [gt, g]: 3}, "min": 10.0 if g == 1 else 35.0, "station": "bench"})

## Arrow types: id -> [name, effect, damage multiplier]
const ARROWS := {
	"pfeile": ["Pfeile", "", 1.0],
	"eisenpfeile": ["Eisenpfeile", "pierce", 1.35],
	"feuerpfeile": ["Feuerpfeile", "fire", 1.15],
	"frostpfeile": ["Frostpfeile", "frost", 1.1],
	"giftpfeile": ["Giftpfeile", "poison", 1.0],
}
const ARROW_ORDER := ["pfeile", "eisenpfeile", "feuerpfeile", "frostpfeile", "giftpfeile"]

## Spells: learned through scrolls (flags "spell_<id>"); feuerball is taught by Ysara.
const SPELLS := {
	"feuerball": {"name": "Feuerball", "cost": 1.0, "desc": "Explodiert beim Aufprall und trifft Gegner in der Nähe."},
	"frostlanze": {"name": "Frostlanze", "cost": 1.2, "desc": "Durchbohrt Gegner in einer Linie und verlangsamt sie."},
	"kettenblitz": {"name": "Kettenblitz", "cost": 1.5, "desc": "Springt von Gegner zu Gegner (bis zu 4)."},
	"heilung": {"name": "Heilung", "cost": 1.8, "desc": "Heilt dich sofort, stärker mit Magie und Heilkunde."},
	"feuersturm": {"name": "Feuersturm", "cost": 2.6, "desc": "Ein Flammenring um dich herum trifft alle Gegner in der Nähe."},
}
## Special attacks, unlocked by skill value (no classes). id -> data
const SPECIALS := {
	"wirbel": {"name": "Wirbelschlag", "skill": "schwert", "min": 20.0, "cd": 6.0, "desc": "Trifft alle Gegner rund um dich."},
	"sturm": {"name": "Sturmangriff", "skill": "schwert", "min": 45.0, "cd": 8.0, "desc": "Stürmt nach vorn und trifft alles auf dem Weg."},
	"hinrichtung": {"name": "Hinrichtung", "skill": "schwert", "min": 70.0, "cd": 12.0, "desc": "Ein gewaltiger Hieb mit dreifachem Schaden, betäubt."},
	"faecher": {"name": "Fächerschuss", "skill": "bogen", "min": 20.0, "cd": 6.0, "desc": "Fünf Pfeile auf einmal (kostet 1 Pfeil)."},
	"durchschuss": {"name": "Durchschuss", "skill": "bogen", "min": 45.0, "cd": 8.0, "desc": "Ein schwerer Pfeil, der alles durchschlägt."},
	"pfeilhagel": {"name": "Pfeilhagel", "skill": "bogen", "min": 70.0, "cd": 14.0, "desc": "Pfeile regnen vor dir auf ein großes Gebiet."},
	"arkan": {"name": "Arkane Welle", "skill": "magie", "min": 35.0, "cd": 9.0, "desc": "Stößt Gegner zurück und verlangsamt sie."},
	"manaschild": {"name": "Manaschild", "skill": "magie", "min": 60.0, "cd": 20.0, "desc": "Halbiert Schaden für 8 Sekunden."},
}
const SPECIAL_ORDER := ["wirbel", "sturm", "hinrichtung", "faecher", "durchschuss", "pfeilhagel", "arkan", "manaschild"]


func special_known(id: String) -> bool:
	var d: Dictionary = SPECIALS[id]
	return float(skills[d["skill"]]) >= float(d["min"])


func current_special() -> String:
	var s: String = flags.get("special_sel", "")
	if s != "" and special_known(s):
		return s
	for k in SPECIAL_ORDER:
		if special_known(k):
			return k
	return ""


func cycle_special() -> String:
	var cur := SPECIAL_ORDER.find(current_special())
	for i in range(1, SPECIAL_ORDER.size() + 1):
		var nx: String = SPECIAL_ORDER[(cur + i) % SPECIAL_ORDER.size()]
		if special_known(nx):
			flags["special_sel"] = nx
			return nx
	return ""


const SPELL_ORDER := ["feuerball", "frostlanze", "kettenblitz", "heilung", "feuersturm"]
const RECIPES := [
	{"id": "pfeile", "name": "Pfeile schnitzen", "skill": "handwerk", "cost": {"holz": 1}, "station": ""},
	{"id": "eisenpfeile", "name": "Eisenpfeile (durchschlagend)", "skill": "handwerk", "cost": {"holz": 1, "erz": 1}, "min": 8.0},
	{"id": "feuerpfeile", "name": "Feuerpfeile (Brand)", "skill": "handwerk", "cost": {"holz": 1, "pilze": 1}, "min": 12.0},
	{"id": "giftpfeile", "name": "Giftpfeile (Gift)", "skill": "handwerk", "cost": {"holz": 1, "giftdruese": 1}, "min": 15.0},
	{"id": "frostpfeile", "name": "Frostpfeile (verlangsamt)", "skill": "handwerk", "cost": {"holz": 1, "frostkristall": 1}, "min": 25.0},
	{"id": "rolle_frostlanze", "name": "Schriftrolle: Frostlanze", "skill": "magie", "cost": {"frostkristall": 4, "essenz": 2}, "min": 15.0},
	{"id": "rolle_heilung", "name": "Schriftrolle: Heilung", "skill": "magie", "cost": {"kraeuter": 8, "essenz": 2}, "min": 10.0},
	{"id": "rolle_kettenblitz", "name": "Schriftrolle: Kettenblitz", "skill": "magie", "cost": {"sonnenstaub": 4, "essenz": 3}, "min": 30.0},
	{"id": "rolle_feuersturm", "name": "Schriftrolle: Feuersturm", "skill": "magie", "cost": {"pilze": 6, "rissglas": 2, "essenz": 4}, "min": 45.0},
	{"id": "kurzschwert:1:glut", "name": "Glutschwert (Feuerball bei Treffer)", "skill": "schmieden", "cost": {"erz": 8, "pilze": 4, "essenz": 2}, "min": 20.0},
	{"id": "jagdbogen:1:glut", "name": "Glutbogen (Feuerball bei Treffer)", "skill": "handwerk", "cost": {"holz": 8, "pilze": 4, "essenz": 2}, "min": 22.0},
	{"id": "saebel:2:frost", "name": "Frostsäbel (Frostlanze bei Treffer)", "skill": "schmieden", "cost": {"erz": 14, "frostkristall": 5, "essenz": 3}, "min": 40.0},
	{"id": "langbogen:2:frost", "name": "Reifbogen (Frostlanze bei Treffer)", "skill": "handwerk", "cost": {"holz": 14, "frostkristall": 5, "essenz": 3}, "min": 42.0},
	{"id": "langschwert:4:donner", "name": "Donnerklinge (Kettenblitz bei Treffer)", "skill": "schmieden", "cost": {"erz": 26, "sonnenstaub": 6, "essenz": 5}, "min": 60.0},
	{"id": "kompositbogen:4:donner", "name": "Sturmsehne (Kettenblitz bei Treffer)", "skill": "handwerk", "cost": {"holz": 24, "sonnenstaub": 6, "essenz": 5}, "min": 62.0},
	{"id": "zweihaender:7:glut+wolf", "name": "Rissgeschmiedeter Glutzweihänder", "skill": "schmieden", "cost": {"erz": 40, "rissglas": 6, "essenz": 8}, "min": 85.0},
	{"id": "armbrust:7:donner+falke", "name": "Rissgeschmiedete Donnerarmbrust", "skill": "handwerk", "cost": {"holz": 30, "erz": 12, "rissglas": 6, "essenz": 8}, "min": 85.0},
	{"id": "trank_klein", "name": "Kleiner Heiltrank", "skill": "heilkunde", "cost": {"kraeuter": 1}, "station": ""},
	{"id": "fackel", "name": "Fackel", "skill": "handwerk", "cost": {"holz": 1, "felle": 1}, "station": ""},
	{"id": "angel", "name": "Angel", "skill": "handwerk", "cost": {"holz": 2, "felle": 1}, "station": ""},
	{"id": "bratfisch", "name": "Gebratene Forelle", "skill": "kochen", "cost": {"forelle": 1}, "station": "fire"},
	{"id": "aaleintopf", "name": "Aal-Eintopf", "skill": "kochen", "cost": {"aal": 1, "pilze": 1}, "min": 8.0, "station": "fire"},
	{"id": "eissuppe", "name": "Eisfisch-Suppe", "skill": "kochen", "cost": {"eisfisch": 1, "kraeuter": 1}, "min": 15.0, "station": "fire"},
	{"id": "karpfen_gewuerzt", "name": "Gewürzter Goldkarpfen", "skill": "kochen", "cost": {"goldkarpfen": 1, "sonnenstaub": 1}, "min": 20.0, "station": "fire"},
	{"id": "schattenmahl", "name": "Schattenfisch-Ragout", "skill": "kochen", "cost": {"schattenfisch": 1, "kraeuter": 1}, "min": 30.0, "station": "fire"},
	{"id": "festmahl", "name": "Hecht-Festmahl", "skill": "kochen", "cost": {"riesenhecht": 1, "kraeuter": 2, "pilze": 1}, "min": 25.0, "station": "fire"},
	{"id": "gemuesesuppe", "name": "Gemüsesuppe", "skill": "kochen", "cost": {"ruebe": 1, "kartoffel": 1, "kraeuter": 1}, "station": "fire"},
	{"id": "omelett", "name": "Kräuter-Omelett", "skill": "kochen", "cost": {"ei": 2, "kraeuter": 1, "tomate": 1}, "min": 8.0, "station": "fire"},
	{"id": "erdbeermilch", "name": "Erdbeermilch", "skill": "kochen", "cost": {"erdbeere": 2, "milch": 1}, "min": 10.0, "station": "fire"},
	{"id": "maisbrot", "name": "Maisbrot", "skill": "kochen", "cost": {"mais": 2, "ei": 1}, "min": 12.0, "station": "fire"},
	{"id": "frosttorte", "name": "Frostbeerentorte", "skill": "kochen", "cost": {"frostbeere": 2, "milch": 1, "ei": 1}, "min": 20.0, "station": "fire"},
	{"id": "kuerbiskuchen", "name": "Kürbiskuchen", "skill": "kochen", "cost": {"kuerbis": 1, "ei": 1, "milch": 1}, "min": 25.0, "station": "fire"},
	{"id": "moebel_hocker", "name": "Möbel: Hocker", "skill": "handwerk", "cost": {"holz": 3}, "station": "bench"},
	{"id": "moebel_kisten", "name": "Möbel: Kistenstapel", "skill": "handwerk", "cost": {"holz": 6}, "min": 5.0, "station": "bench"},
	{"id": "moebel_fass", "name": "Möbel: Fässerstapel", "skill": "handwerk", "cost": {"holz": 5, "erz": 1}, "min": 10.0, "station": "bench"},
	{"id": "moebel_weinfass", "name": "Möbel: Weinfass", "skill": "handwerk", "cost": {"holz": 6, "erz": 2}, "min": 15.0, "station": "bench"},
	{"id": "futter", "name": "Tierfutter mahlen", "skill": "landwirtschaft", "cost": {"mais": 1}, "station": ""},
	{"id": "trank", "name": "Heiltrank brauen", "skill": "heilkunde", "cost": {"kraeuter": 2}, "station": "brew"},
	{"id": "manatrank", "name": "Manatrank", "skill": "heilkunde", "cost": {"pilze": 2, "kraeuter": 1}, "min": 8.0, "station": "brew"},
	{"id": "kraft", "name": "Stärketrank", "skill": "heilkunde", "cost": {"giftdruese": 1, "kraeuter": 2}, "min": 15.0, "station": "brew"},
	{"id": "schutz", "name": "Schutztrank", "skill": "heilkunde", "cost": {"erz": 1, "pilze": 1, "kraeuter": 2}, "min": 20.0, "station": "brew"},
	{"id": "lederkappe", "name": "Lederkappe", "skill": "handwerk", "cost": {"felle": 2}, "min": 5.0},
	{"id": "lederwams", "name": "Lederwams", "skill": "handwerk", "cost": {"felle": 4}, "min": 10.0},
	{"id": "holzschild", "name": "Holzschild", "skill": "handwerk", "cost": {"holz": 4}, "min": 8.0},
	{"id": "langbogen", "name": "Langbogen", "skill": "handwerk", "cost": {"holz": 6, "felle": 1}, "min": 20.0},
	{"id": "klinge", "name": "Klinge schärfen", "skill": "schmieden", "cost": {"erz": 3, "holz": 1}},
	{"id": "eisenhelm", "name": "Eisenhelm", "skill": "schmieden", "cost": {"erz": 4}, "min": 10.0},
	{"id": "langschwert", "name": "Langschwert", "skill": "schmieden", "cost": {"erz": 5, "holz": 1}, "min": 15.0},
	{"id": "eisenschild", "name": "Eisenschild", "skill": "schmieden", "cost": {"erz": 6}, "min": 20.0},
	{"id": "kettenhemd", "name": "Kettenhemd", "skill": "schmieden", "cost": {"erz": 8}, "min": 25.0},
	{"id": "lederstiefel", "name": "Lederstiefel", "skill": "handwerk", "cost": {"felle": 3}, "min": 12.0},
	{"id": "lederhandschuhe", "name": "Lederhandschuhe", "skill": "handwerk", "cost": {"felle": 2}, "min": 6.0},
	{"id": "umhang", "name": "Umhang", "skill": "handwerk", "cost": {"felle": 3, "kraeuter": 1}, "min": 15.0},
	{"id": "kampfstab", "name": "Kampfstab", "skill": "handwerk", "cost": {"holz": 5}, "min": 18.0},
	{"id": "ring:2:baer", "name": "Mithril-Ring des Bären", "skill": "schmieden", "cost": {"erz": 8, "essenz": 3}, "min": 55.0},
	{"id": "amulett:2:eule", "name": "Mithril-Amulett der Eule", "skill": "schmieden", "cost": {"erz": 8, "essenz": 3}, "min": 55.0},
	{"id": "umhang:2:wind", "name": "Mithril-Umhang des Windes", "skill": "handwerk", "cost": {"felle": 12, "essenz": 3}, "min": 60.0},
]
const SAVE_PATH := "user://valdrith_save7.json"
## v1.x save (30-region world); carried over into the big v2.0 world on first start
const OLD_SAVE_PATH := "user://valdrith_save6.json"
## world version stored in every save: 2 = 1024x1024 world with 60 regions
const WORLD_VERSION := 2
## set when an old save was just carried over (main shows a short note)
var migrated := false

var skills := {}
## true while a game controller is the last used input (menus then get keyboard/pad focus)
var pad := false
var inv := {}
var flags := {}
var hp := 40.0
var mana := 20.0
var weapon_bonus := 0
var equip := {}
var explored := PackedByteArray()
## fog-of-war grid on the world map: EXP_N x EXP_N cells of 8x8 tiles
const EXP_N := 128

var _sfx := {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var music_player: AudioStreamPlayer
var _music_name := ""
var _music_players: Array[AudioStreamPlayer] = []
var _music_track := ""
const MUSIC_VOL := -7.0
## Orchestral tracks by Tanner Helland (CC BY 4.0), see music/LICENSE*.
const MUSIC_SETS := {
	"title": ["find_you"],
	"world": ["home", "the_journey", "from_here", "remember", "forest_awakes"],
	"town": ["home", "remember"],
	"night": ["hidden_tears", "the_haunting"],
	"snow": ["the_journey", "hidden_tears"],
	"desert": ["nevermore", "cyarons_gate"],
	"moor": ["the_haunting", "nevermore"],
	"dungeon": ["halls_of_despair", "the_haunting"],
	"boss": ["dark_knight", "mist_castle"],
	"final": ["zargansk"],
	"victory": ["now_or_never"],
}


## Volume settings (0..1) kept in their own file, independent of the save game.
const SETTINGS_PATH := "user://valdrith_settings.json"
const VOLUME_BUSES := {"Master": "Gesamt", "Music": "Musik", "Combat": "Kampf", "Ui": "Effekte & Menü"}
const COMBAT_SFX := ["swing", "hit", "arrow", "fireball", "explode", "hurt", "roar", "enemy_die"]
var volumes := {"Master": 1.0, "Music": 0.8, "Combat": 0.9, "Ui": 0.8}
## Graphics quality: 0 Niedrig, 1 Mittel, 2 Hoch. Phones start on Niedrig.
const GFX_NAMES := ["Niedrig", "Mittel", "Hoch"]
var gfx := 2
var intro_seen := false
signal gfx_changed


func set_gfx(q: int) -> void:
	gfx = clampi(q, 0, 2)
	save_settings()
	gfx_changed.emit()

## PC key bindings: action -> [name, default physical keys]. Esc always opens/closes the menu.
const KEY_ACTIONS := {
	"up": ["Hoch", [KEY_W, KEY_UP]], "down": ["Runter", [KEY_S, KEY_DOWN]],
	"left": ["Links", [KEY_A, KEY_LEFT]], "right": ["Rechts", [KEY_D, KEY_RIGHT]],
	"attack": ["Schwert", [KEY_J, KEY_SPACE]], "shoot": ["Bogen", [KEY_K]], "swap_arrow": ["Pfeilart wechseln", [KEY_R]],
	"cast": ["Zauber", [KEY_L]], "swap_spell": ["Zauber wechseln", [KEY_F]],
	"special": ["Spezialattacke", [KEY_I]], "swap_special": ["Spezial wechseln", [KEY_O]],
	"dodge": ["Ausweichrolle", [KEY_SHIFT, KEY_C]], "interact": ["Aktion", [KEY_E]], "potion": ["Heiltrank", [KEY_Q]],
	"mount": ["Reiten", [KEY_T]], "menu": ["Menü", [KEY_TAB, KEY_M]],
}
var keys := {}
## Controller bindings: action -> button (JOY_BUTTON_*, triggers as 100 + axis). Moving (stick/d-pad)
## and Start (menu) are fixed.
const PAD_TRIG := 100
const PAD_ACTIONS := {
	"attack": JOY_BUTTON_A, "shoot": JOY_BUTTON_X, "cast": JOY_BUTTON_Y, "interact": JOY_BUTTON_B,
	"potion": JOY_BUTTON_LEFT_SHOULDER, "special": JOY_BUTTON_RIGHT_SHOULDER, "dodge": PAD_TRIG + JOY_AXIS_TRIGGER_LEFT,
	"swap_arrow": PAD_TRIG + JOY_AXIS_TRIGGER_RIGHT, "mount": JOY_BUTTON_LEFT_STICK, "swap_special": JOY_BUTTON_RIGHT_STICK,
	"swap_spell": JOY_BUTTON_BACK,
}
var pad_keys := {}


func pad_action(b: int) -> String:
	for a in pad_keys:
		if int(pad_keys[a]) == b:
			return a
	return ""


func bind_pad(action: String, b: int) -> void:
	for a in pad_keys:
		if int(pad_keys[a]) == b:
			pad_keys[a] = -1
	pad_keys[action] = b
	save_settings()


static func pad_name(b: int) -> String:
	var n := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
		JOY_BUTTON_RIGHT_SHOULDER: "RB", PAD_TRIG + JOY_AXIS_TRIGGER_LEFT: "LT", PAD_TRIG + JOY_AXIS_TRIGGER_RIGHT: "RT",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide",
		JOY_BUTTON_MISC1: "Teilen", JOY_BUTTON_PADDLE1: "P1", JOY_BUTTON_PADDLE2: "P2", JOY_BUTTON_PADDLE3: "P3", JOY_BUTTON_PADDLE4: "P4"}
	return n.get(b, "–" if b < 0 else "Taste %d" % b)


func default_keys() -> void:
	pad_keys = PAD_ACTIONS.duplicate()
	keys = {}
	for a in KEY_ACTIONS:
		keys[a] = (KEY_ACTIONS[a][1] as Array).duplicate()


func keys_of(action: String) -> Array:
	return keys.get(action, [])


func key_down(action: String) -> bool:
	for k in keys_of(action):
		if Input.is_physical_key_pressed(int(k)):
			return true
	return false


func action_for_key(k: int) -> String:
	for a in keys:
		if (keys[a] as Array).has(k):
			return a
	return ""


## Puts key k on slot i of an action; the key is removed from every other action.
func bind_key(action: String, i: int, k: int) -> void:
	for a in keys:
		(keys[a] as Array).erase(k)
	var arr: Array = keys[action]
	if i < arr.size():
		arr[i] = k
	else:
		arr.append(k)
	save_settings()


func unbind_key(action: String, i: int) -> void:
	var arr: Array = keys[action]
	if i < arr.size():
		arr.remove_at(i)
	save_settings()


static func key_name(k: int) -> String:
	var de := {KEY_SPACE: "Leertaste", KEY_SHIFT: "Umschalt", KEY_CTRL: "Strg", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ENTER: "Enter",
		KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_BACKSPACE: "Rücktaste", KEY_CAPSLOCK: "Feststell",
		KEY_DELETE: "Entf", KEY_INSERT: "Einfg", KEY_HOME: "Pos1", KEY_END: "Ende", KEY_PAGEUP: "Bild↑", KEY_PAGEDOWN: "Bild↓"}
	if de.has(k):
		return de[k]
	var s := OS.get_keycode_string(k)
	return s if s != "" else "?"


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"volumes": volumes, "keys": keys, "pad": pad_keys, "gfx": gfx, "intro": intro_seen}))


func _setup_buses() -> void:
	default_keys()
	gfx = 0 if OS.has_feature("mobile") else 2
	for b in ["Music", "Combat", "Ui"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	if FileAccess.file_exists(SETTINGS_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if typeof(d) == TYPE_DICTIONARY:
			for k in d.get("volumes", {}):
				if volumes.has(k):
					volumes[k] = clampf(float(d["volumes"][k]), 0.0, 1.0)
			intro_seen = bool(d.get("intro", false))
			if d.has("gfx"):
				gfx = clampi(int(d["gfx"]), 0, 2)
			for a in d.get("pad", {}):
				if pad_keys.has(a):
					pad_keys[a] = int(d["pad"][a])
			for a in d.get("keys", {}):
				if keys.has(a) and typeof(d["keys"][a]) == TYPE_ARRAY:
					keys[a] = (d["keys"][a] as Array).map(func(x): return int(x))
	for k in volumes:
		set_volume(k, volumes[k], false)


func set_volume(bus: String, v: float, store := true) -> void:
	volumes[bus] = v
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)
	if store:
		save_settings()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_build_recipes()
	reset_state()
	load_game()
	for n in ["swing", "hit", "arrow", "fireball", "explode", "pickup", "hurt", "skill", "door",
			"chest", "roar", "enemy_die", "craft", "select", "victory", "dice", "card"]:
		_sfx[n] = load("res://audio/%s.wav" % n)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.volume_db = -80.0
		mp.bus = "Music"
		add_child(mp)
		mp.finished.connect(_on_music_finished.bind(mp))
		_music_players.append(mp)
	music_player = _music_players[0]


func reset_state() -> void:
	skills = {}
	for k in SKILL_ORDER:
		skills[k] = 0.0
	skills["schwert"] = 5.0
	skills["bogen"] = 2.0
	equip = {"waffe": "kurzschwert", "bogen": "kurzbogen"}
	explored = PackedByteArray()
	explored.resize(EXP_N * EXP_N)
	inv = {"gold": 0, "holz": 0, "kraeuter": 0, "erz": 0, "pfeile": 15, "trank": 2, "schluessel": 0, "splitter": 0, "pilze": 0, "felle": 0,
		"essenz": 0, "eisenpfeile": 0, "feuerpfeile": 0, "frostpfeile": 0, "giftpfeile": 0,
		"frostkristall": 0, "sonnenstaub": 0, "giftdruese": 0, "rissglas": 0, "spinnenseide": 0, "golemkern": 0, "chitin": 0,
		"trank_klein": 2, "manatrank": 0, "kraft": 0, "schutz": 0, "fackel": 1}
	buffs = {}
	flags = {}
	weapon_bonus = 0
	hp = max_hp()
	mana = max_mana()


# ------------------------------------------------------------------ skills
func gear_stat(stat: String) -> float:
	var total := 0.0
	var sets := {}
	for slot in equip:
		var id: String = equip[slot]
		var d := Items.def(id)
		total += float(d.get(stat, 0))
		if d.has("set"):
			sets[d["set"]] = int(sets.get(d["set"], 0)) + 1
	for s in sets:
		if int(sets[s]) >= 2:
			total += float(Items.SETS[s]["bonus2"].get(stat, 0.0))
		if int(sets[s]) >= 4:
			total += float(Items.SETS[s]["bonus4"].get(stat, 0.0))
	return total + Talents.bonus(stat)


func set_counts() -> Dictionary:
	var sets := {}
	for slot in equip:
		var d := Items.def(str(equip[slot]))
		if d.has("set"):
			sets[d["set"]] = int(sets.get(d["set"], 0)) + 1
	return sets


## Puts a gem into the first free socket. where: "" = bag, otherwise the equip slot.
func socket_gem(item_id: String, gem_id: String, where: String) -> String:
	if int(inv.get(gem_id, 0)) <= 0:
		return "Kein Edelstein da."
	var sp := Items.split_sockets(item_id)
	var codes: Array = Array(sp[1])
	var free := codes.find("_")
	if free < 0:
		return "Kein freier Sockel."
	var g := gem_id.split(":")
	codes[free] = str(Items.GEMS[g[1]]["code"]) + g[2]
	var nid := Items.with_sockets(str(sp[0]), codes)
	inv[gem_id] = int(inv[gem_id]) - 1
	_replace_item(item_id, nid, where)
	play_sfx("craft", 0.0)
	Chronik.count("gems")
	return "%s eingesetzt." % Items.gem_name(gem_id)


## Adds a socket (costs essence and gold).
func add_socket(item_id: String, where: String) -> String:
	var sp := Items.split_sockets(item_id)
	var codes: Array = Array(sp[1])
	if codes.size() >= Items.max_sockets(item_id):
		return "Mehr Sockel passen hier nicht hinein."
	var cost_e := 2 + 3 * codes.size()
	var cost_g := 150 * (codes.size() + 1)
	if int(inv.get("essenz", 0)) < cost_e or int(inv["gold"]) < cost_g:
		return "Du brauchst %d Essenz und %d Gold." % [cost_e, cost_g]
	inv["essenz"] -= cost_e
	inv["gold"] -= cost_g
	codes.append("_")
	_replace_item(item_id, Items.with_sockets(str(sp[0]), codes), where)
	play_sfx("craft", 0.0)
	return "Ein neuer Sockel ist gebohrt."


## Breaks all gems out of an item (the gems are destroyed, the sockets stay).
func clear_sockets(item_id: String, where: String) -> String:
	var sp := Items.split_sockets(item_id)
	var codes: Array = []
	for c in sp[1]:
		codes.append("_")
	_replace_item(item_id, Items.with_sockets(str(sp[0]), codes), where)
	return "Die Edelsteine zerbrechen. Die Sockel sind wieder frei."


func socket_cost_text(item_id: String) -> String:
	var n := Items.socket_codes(item_id).size()
	return "%d Essenz, %d Gold" % [2 + 3 * n, 150 * (n + 1)]


func _replace_item(old_id: String, new_id: String, where: String) -> void:
	if where != "":
		equip[where] = new_id
	else:
		inv[old_id] = int(inv.get(old_id, 0)) - 1
		if int(inv[old_id]) <= 0:
			inv.erase(old_id)
		inv[new_id] = int(inv.get(new_id, 0)) + 1


func max_hp() -> float:
	return (40.0 + skills["zaehigkeit"] * 0.6 + gear_stat("hp") + 5.0 * Factions.rank("garde") + Home.hp_bonus()) * (1.1 if Shrines.is_on("solis") else 1.0) * (1.15 if Mastery.on("zaehigkeit") else 1.0)


func crit_chance() -> float:
	return skills["schwert"] / 300.0 + gear_stat("crit") + (0.08 if Shrines.is_on("umbra") else 0.0) + (0.05 if Mastery.on("schwert") else 0.0)


var weather_speed := 1.0
var weather_bow := 1.0


func move_speed() -> float:
	return (78.0 + gear_stat("speed")) * weather_speed * (1.08 if buffs.has("m_jaeger") else 1.0) * mount_mult * (1.08 if Shrines.is_on("tempus") else 1.0)


## Speed factor while riding (set by the player).
var mount_mult := 1.0


func meal_dmg() -> float:
	return 1.12 if buffs.has("m_kraft") else (1.08 if buffs.has("m_fest") else 1.0)


func max_mana() -> float:
	return 20.0 + skills["magie"] * 0.4 + gear_stat("mana") + 6.0 * Factions.rank("zirkel")


func defense() -> float:
	return (gear_stat("def") + 3.0 * Factions.rank("garde")) * (1.12 if Shrines.is_on("ferrum") else 1.0) * (1.1 if Mastery.on("parieren") else 1.0)


## Elemental resistance 0..0.75 (fire, frost, poison, shadow): gear, gems, talents, blessings.
const RESISTS := {"fire": "Feuer", "frost": "Frost", "poison": "Gift", "shadow": "Schatten"}


func resist(elem: String) -> float:
	var r := gear_stat("res_" + elem) + gear_stat("res_all")
	if elem == "shadow" and Shrines.is_on("solis"):
		r += 0.1
	if elem == "poison" and Shrines.is_on("gaia"):
		r += 0.1
	if elem == "fire" and Shrines.is_on("ferrum"):
		r += 0.1
	if elem == "frost" and buffs.has("m_geist"):
		r += 0.1
	return clampf(r, 0.0, 0.75)


func block_chance() -> float:
	if not equip.has("schild"):
		return 0.0
	return 0.08 + gear_stat("block") + skills["parieren"] * 0.004 + (0.1 if Mastery.on("parieren") else 0.0)


## damage multiplier while a special attack runs (talent "Klingensturm")
var special_mult := 1.0


func sword_damage() -> float:
	return special_mult * (1.0 + Talents.bonus("atk_pct") + (Talents.bonus("berserk") if hp < max_hp() * 0.4 else 0.0)) * (4.0 + skills["schwert"] * 0.14 + weapon_bonus + gear_stat("atk")) * (1.25 if buffs.has("kraft") else 1.0) * meal_dmg() * (1.15 if Mastery.on("schwert") else 1.0)


func bow_damage() -> float:
	return special_mult * (1.0 + Talents.bonus("bow_pct")) * (3.5 + skills["bogen"] * 0.15 + gear_stat("bow")) * (1.25 if buffs.has("kraft") else 1.0) * (1.0 + 0.04 * Factions.rank("waldhueter")) * weather_bow * meal_dmg() * (1.1 if buffs.has("m_jaeger") else 1.0) * (1.15 if Mastery.on("bogen") else 1.0)


func potion_heal() -> float:
	return (30.0 + skills["heilkunde"] * 0.5 + 5.0 * Factions.rank("waldhueter")) * (1.5 if Mastery.on("heilkunde") else 1.0) * (1.0 + Talents.bonus("potion"))


func spell_damage() -> float:
	return special_mult * (1.0 + Talents.bonus("spell_pct")) * (8.0 + skills["magie"] * 0.18 + gear_stat("spell") * 1.5) * (1.0 + 0.04 * Factions.rank("zirkel")) * (1.12 if buffs.has("m_geist") else 1.0) * (1.15 if Shrines.is_on("aether") else 1.0) * (1.15 if Mastery.on("magie") else 1.0)


func spell_cost() -> float:
	return maxf(3.0, 7.0 - skills["magie"] * 0.04) * (0.75 if Mastery.on("magie") else 1.0) * (1.0 - minf(0.5, Talents.bonus("spell_cost")))


## Level of the area the player is in (set by main); scales armour value.
var area_level := 1


func armor_reduction() -> float:
	var df := defense()
	return minf(0.8, df / (df + 10.0 + 9.0 * area_level))


func damage_taken(d: float) -> float:
	return d * (1.0 - skills["zaehigkeit"] * 0.003) * (1.0 - armor_reduction()) * (0.75 if buffs.has("schutz") else 1.0) * (0.5 if buffs.has("manaschild") else 1.0) * (0.88 if buffs.has("m_schatten") else (0.92 if buffs.has("m_fest") else 1.0))


## Uses a consumable; returns a message.
func use_item(id: String) -> String:
	if int(inv.get(id, 0)) <= 0:
		return "Nichts mehr da."
	match id:
		"trank", "trank_klein":
			if hp >= max_hp() - 0.5:
				return "Du bist unverletzt."
			var heal := potion_heal() * (1.0 if id == "trank" else 0.5)
			hp = minf(max_hp(), hp + heal)
			use_skill("heilkunde")
		"manatrank":
			mana = max_mana()
		"kraft", "schutz":
			buffs[id] = 90.0
		"fackel":
			buffs["fackel"] = 180.0
		_ when MEALS.has(id):
			for k in buffs.keys():
				if str(k).begins_with("m_"):
					buffs.erase(k)
			buffs[MEALS[id][0]] = MEALS[id][1] * (2.0 if Mastery.on("kochen") else 1.0)
		_:
			return ""
	inv[id] = int(inv[id]) - 1
	play_sfx("pickup", 0.0)
	return "%s benutzt." % ITEM_NAMES.get(id, id)


func tick_buffs(delta: float) -> void:
	if buffs.has("m_leben") or buffs.has("m_fest"):
		hp = minf(max_hp(), hp + max_hp() * (0.012 if buffs.has("m_leben") else 0.008) * delta)
	if buffs.has("m_geist"):
		mana = minf(max_mana(), mana + 1.5 * delta)
	for k in buffs.keys():
		buffs[k] = float(buffs[k]) - delta
		if buffs[k] <= 0.0:
			buffs.erase(k)
			toast.emit("%s lässt nach." % {"kraft": "Der Stärketrank", "schutz": "Der Schutztrank", "fackel": "Die Fackel", "manaschild": "Der Manaschild"}.get(k, MEAL_NAMES.get(k, k)), Color(0.8, 0.8, 0.8))


## Enemy power curve by area level (1..30): roughly how much stronger the player gets.
static func level_power(lvl: int) -> float:
	var l := float(maxi(lvl, 1) - 1)
	return 1.0 + 0.2 * l + 0.0035 * l * l


## Skill soft cap: rises with every region the player has unlocked.
func skill_cap() -> float:
	if ng() > 0:
		return 100.0
	return minf(100.0, 14.0 + 1.5 * float(flags.get("regions_open", 1)))


## Weltenherz-Modus (New Game+): cycle number, level bonus and legendary luck.
func ng() -> int:
	return int(flags.get("ng", 0))


func ng_bonus() -> int:
	return 20 * ng()


func ng_legend_mult() -> float:
	return 1.0 + 0.5 * ng()


func spell_known(id: String) -> bool:
	if id == "feuerball":
		return flags.get("feuerball", false)
	return flags.get("spell_" + id, false)


func current_spell() -> String:
	var s: String = flags.get("spell_sel", "feuerball")
	return s if spell_known(s) else "feuerball"


func current_arrow() -> String:
	var a: String = flags.get("arrow_sel", "pfeile")
	return a if int(inv.get(a, 0)) > 0 else "pfeile"


func cycle_spell() -> String:
	var cur := SPELL_ORDER.find(current_spell())
	for i in range(1, SPELL_ORDER.size() + 1):
		var nx: String = SPELL_ORDER[(cur + i) % SPELL_ORDER.size()]
		if spell_known(nx):
			flags["spell_sel"] = nx
			return nx
	return current_spell()


func cycle_arrow() -> String:
	var cur := ARROW_ORDER.find(str(flags.get("arrow_sel", "pfeile")))
	for i in range(1, ARROW_ORDER.size() + 1):
		var nx: String = ARROW_ORDER[(cur + i) % ARROW_ORDER.size()]
		if int(inv.get(nx, 0)) > 0 or nx == "pfeile":
			flags["arrow_sel"] = nx
			return nx
	return "pfeile"


func spell_cost_of(id: String) -> float:
	return spell_cost() * float(SPELLS[id]["cost"])


# ------------------------------------------------------------------ gear & trade
func equip_item(id: String) -> void:
	if not Items.is_gear(id) or int(inv.get(id, 0)) <= 0:
		return
	var slot: String = Items.def(id)["slot"]
	if equip.has(slot):
		add_item(equip[slot], 1, false)
	inv[id] -= 1
	equip[slot] = id
	hp = minf(hp, max_hp())


func unequip(slot: String) -> void:
	if equip.has(slot) and slot != "waffe" and slot != "bogen":
		add_item(equip[slot], 1, false)
		equip.erase(slot)
		hp = minf(hp, max_hp())


func buy_price(id: String) -> int:
	return maxi(1, int(Items.price(id) * (1.0 - 0.05 * Factions.rank("liga"))))


func sell_price(id: String) -> int:
	return maxi(1, int(Items.price(id) * 0.4 * (1.0 + 0.05 * Factions.rank("liga"))))


func buy(id: String) -> String:
	var p := buy_price(id)
	if int(inv["gold"]) < p:
		return "Nicht genug Gold."
	inv["gold"] -= p
	if id == "pfeile":
		add_item("pfeile", 10, false)
		return "10 Pfeile gekauft."
	add_item(id, 1, false)
	return "%s gekauft." % Items.item_name(id)


func sell(id: String) -> String:
	if int(inv.get(id, 0)) <= 0:
		return ""
	inv[id] -= 1
	var g := sell_price(id)
	inv["gold"] += g
	return "%s für %d Gold verkauft." % [Items.item_name(id), g]


const METAL_BASES := ["dolch", "kurzschwert", "saebel", "langschwert", "streitkolben", "kriegsaxt", "zweihaender",
	"kettenhemd", "schuppenpanzer", "plattenruestung", "eisenhelm", "visierhelm", "eisenschild", "turmschild",
	"panzerhandschuhe", "panzerstiefel", "armbrust"]
const WOOD_BASES := ["kampfstab", "zauberstab", "kurzbogen", "jagdbogen", "langbogen", "kompositbogen", "holzschild", "rundschild"]


## What salvaging an item yields: {material: amount}.
func salvage_yield(id: String) -> Dictionary:
	var d := Items.def(id)
	if d.is_empty():
		return {}
	var base: String = str(d.get("base", ""))
	var tier := int(d.get("tier", 0))
	var rarity := int(d.get("rarity", 0))
	var mat := "felle"
	if base in METAL_BASES or (base == "" and d["slot"] in ["waffe", "ruestung", "helm", "schild", "handschuhe"]):
		mat = "erz"
	elif base in WOOD_BASES or d["slot"] == "bogen":
		mat = "holz"
	elif d["slot"] in ["ring", "amulett"]:
		mat = "erz"
	var out := {mat: 1 + tier + int(skills["schmieden"] / 40.0)}
	if rarity > 0:
		out["essenz"] = rarity + (2 if rarity >= 3 else 0)
	return out


func salvage(id: String) -> String:
	if int(inv.get(id, 0)) <= 0 or not Items.is_gear(id):
		return "Nichts zum Zerlegen."
	var y := salvage_yield(id)
	inv[id] -= 1
	if inv[id] <= 0:
		inv.erase(id)
	var parts := []
	for k in y:
		inv[k] = int(inv.get(k, 0)) + int(y[k])
		parts.append("%d %s" % [y[k], ITEM_NAMES.get(k, k)])
	use_skill("schmieden")
	return "%s zerlegt: %s" % [Items.item_name(id), ", ".join(parts)]


func salvage_all_junk() -> String:
	## Salvages every unequipped plain (no affix) item.
	var n := 0
	for k in inv.keys():
		if Items.is_gear(k) and int(Items.def(k).get("rarity", 0)) == 0:
			while int(inv.get(k, 0)) > 0:
				salvage(k)
				n += 1
	return "%d einfache Gegenstände zerlegt." % n if n > 0 else "Keine einfachen Gegenstände im Gepäck."


func sellables() -> Array:
	var out := []
	for k in inv:
		if int(inv[k]) > 0 and (Items.is_gear(k) or Items.is_gem(str(k)) or k in ["holz", "erz", "felle", "kraeuter", "pilze", "essenz"]):
			out.append(k)
	return out


## Use-based learning: the lower the skill, the higher the chance to improve.
func use_skill(s: String) -> void:
	var v: float = skills[s]
	if v >= 100.0:
		return
	# slow, use-based gains; above the region cap progress nearly stops
	var chance := 0.32 * (1.0 - v / 100.0) + 0.03
	if v >= skill_cap():
		chance *= 0.08
	if randf() > chance:
		return
	var amount := snappedf(maxf(0.1, (100.0 - v) / 90.0 * randf_range(0.3, 1.0)), 0.1)
	skills[s] = minf(100.0, v + amount)
	skill_gained.emit(s, amount, skills[s])
	play_sfx("skill", 0.0)


## Direct skill experience (quest rewards). Ignores the cap but shrinks near 100.
func train(s: String, amount: float) -> void:
	var v: float = skills[s]
	var a := snappedf(amount * (1.0 - v / 130.0), 0.1)
	if a <= 0.0 or v >= 100.0:
		return
	skills[s] = minf(100.0, v + a)
	skill_gained.emit(s, a, skills[s])


# ------------------------------------------------------------------ items
func add_item(id: String, n: int, announce := true) -> void:
	inv[id] = int(inv.get(id, 0)) + n
	if announce:
		toast.emit("+%d %s" % [n, Items.item_name(id)], Color("f0e0a0") if not Items.is_gem(id) else Color("c0e8ff"))


func has_cost(cost: Dictionary) -> bool:
	for k in cost:
		if int(inv.get(k, 0)) < int(cost[k]):
			return false
	return true


const CRAFT_FAILS := ["Dir fehlen", "Diesen Zauber", "Deine Fähigkeit", "Die Runen verblassen", "Der Stein zerspringt", "Angebrannt",
	"Misslungen", "Der Trank misslingt", "Deine Klinge ist", "Das Metall bricht"]


func craft(id: String) -> String:
	var r := _craft(id)
	for f in CRAFT_FAILS:
		if r.begins_with(f):
			return r
	Chronik.count("crafts")
	if r.begins_with("Lecker"):
		Chronik.count("meals")
	return r


func _craft(id: String) -> String:
	var r: Dictionary = {}
	for rec in recipes:
		if rec["id"] == id:
			r = rec
	if r.is_empty() or not has_cost(r["cost"]):
		return "Dir fehlen die Materialien."
	var sk: String = r["skill"]
	var h: float = skills[sk]
	var need: float = r.get("min", 0.0)
	if id.begins_with("rolle_") and flags.get("spell_" + id.substr(6), false):
		return "Diesen Zauber kennst du bereits."
	if h < need - 10.0:
		return "Deine Fähigkeit reicht noch nicht (%s %d nötig)." % [SKILL_NAMES[sk], roundi(need - 10.0)]
	for k in r["cost"]:
		inv[k] -= r["cost"][k]
	use_skill(sk)
	if id.begins_with("rolle_"):
		var sp := id.substr(6)
		var ch := clampf(0.45 + (h - need) * 0.03, 0.1, 0.95)
		if randf() < ch:
			flags["spell_" + sp] = true
			flags["spell_sel"] = sp
			return "Die Schriftrolle gelingt! Du hast %s gelernt." % SPELLS[sp]["name"]
		return "Die Runen verblassen. (Erfolgschance %d%%) Die Materialien sind verloren." % roundi(ch * 100.0)
	if ARROWS.has(id) and id != "pfeile":
		var na := 3 + int(h / 15.0)
		inv[id] = int(inv.get(id, 0)) + na
		return "Du fertigst %d %s." % [na, ARROWS[id][0]]
	if Items.is_gem(id):
		if randf() < clampf(0.75 + (h - need) * 0.02, 0.5, 0.99):
			inv[id] = int(inv.get(id, 0)) + 1
			return "Geschliffen: %s!" % Items.gem_name(id)
		return "Der Stein zerspringt beim Schleifen."
	if id.begins_with("moebel_"):
		inv[id] = int(inv.get(id, 0)) + 1
		return "Gebaut: %s. Stell es in deinem Haus auf." % Deco.name(id)
	if id == "futter":
		inv["futter"] = int(inv.get("futter", 0)) + 4
		return "Du mahlst 4× Tierfutter."
	if id == "angel":
		inv["angel"] = int(inv.get("angel", 0)) + 1
		return "Du baust eine Angel. Stell dich ans Wasser und drück Aktion."
	if MEALS.has(id):
		var ch2 := clampf(0.7 + (h - need) * 0.02, 0.5, 0.98)
		if randf() < ch2:
			var nm := 1 + (1 if randf() < h / 120.0 else 0)
			inv[id] = int(inv.get(id, 0)) + nm
			return "Lecker! Du kochst %d× %s." % [nm, ITEM_NAMES[id]]
		return "Angebrannt! (Erfolgschance %d%%)" % roundi(ch2 * 100.0)
	if id in ["trank_klein", "manatrank", "kraft", "schutz", "fackel"]:
		var n2 := 1 + (1 if randf() < h / 100.0 else 0)
		if id == "fackel":
			n2 = 2
		if id == "trank_klein" or id == "fackel" or randf() < 0.55 + h * 0.005:
			inv[id] = int(inv.get(id, 0)) + n2
			return "Hergestellt: %d %s." % [n2, ITEM_NAMES[id]]
		return "Misslungen. Die Zutaten sind verloren."
	match id:
		"pfeile":
			var n := 3 + int(h / 12.0)
			inv["pfeile"] += n
			return "Du schnitzt %d Pfeile." % n
		"trank":
			if randf() < 0.6 + h * 0.004:
				inv["trank"] += 1
				return "Der Heiltrank gelingt!"
			return "Der Trank misslingt und verdampft."
		"klinge":
			if weapon_bonus >= 12:
				inv["erz"] += 3
				inv["holz"] += 1
				return "Deine Klinge ist bereits meisterhaft."
			if randf() < 0.35 + h * 0.008:
				weapon_bonus += 2
				return "Die Klinge wird schärfer! (Schärfe +%d)" % weapon_bonus
			return "Das Metall bricht. Übung macht den Meister."
	# gear recipes: success depends on how far the skill exceeds the minimum
	var chance := clampf(0.3 + (h - need) * 0.03 + (0.1 if Shrines.is_on("ferrum") else 0.0) + (0.15 if Mastery.on("handwerk") else 0.0) + Talents.bonus("craft"), 0.05, 0.97)
	if randf() < chance:
		# roll the quality: the higher the skill above the minimum, the better the odds
		var bias := 1.0 + maxf(0.0, h - need) / 12.0
		var q := clampi(roundi(100.0 * pow(randf(), 1.0 / bias)), 50 if (sk == "schmieden" and Mastery.on("schmieden")) else 0, 100)
		var out_id := Items._with_q(id, q)
		add_item(out_id, 1, false)
		return "Du stellst %s her! Qualität %d%%. (Erfolgschance %d%%)" % [Items.item_name(out_id), q, roundi(chance * 100.0)]
	return "Misslungen. (Erfolgschance %d%%) Die Materialien sind verloren." % roundi(chance * 100.0)


# ------------------------------------------------------------------ save
func save_data() -> Dictionary:
	return {"skills": skills, "inv": inv, "flags": flags, "weapon_bonus": weapon_bonus, "hp": hp, "equip": equip, "explored": Marshalls.raw_to_base64(explored), "wv": WORLD_VERSION}


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save_data()))


# ------------------------------------------------------------------ save transfer (PC <-> phone)
const TRANSFER_PREFIX := "VALDRITH1:"


## The whole save as one compact text code (gzip + base64) for copy & paste.
func export_code() -> String:
	var raw := JSON.stringify(save_data()).to_utf8_buffer()
	var packed := raw.compress(FileAccess.COMPRESSION_GZIP)
	return TRANSFER_PREFIX + str(raw.size()) + ":" + Marshalls.raw_to_base64(packed)


## Checks a transfer code; returns the save dictionary or {} if it is broken.
func decode_code(code: String) -> Dictionary:
	var c := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not c.begins_with(TRANSFER_PREFIX):
		return {}
	c = c.substr(TRANSFER_PREFIX.length())
	var sep := c.find(":")
	if sep <= 0:
		return {}
	var n := int(c.substr(0, sep))
	var packed := Marshalls.base64_to_raw(c.substr(sep + 1))
	if packed.is_empty() or n <= 0 or n > 8000000:
		return {}
	var raw := packed.decompress(n, FileAccess.COMPRESSION_GZIP)
	if raw.size() != n:
		return {}
	var data = JSON.parse_string(raw.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not data.has("skills") or not data.has("flags") or not data.has("inv"):
		return {}
	return data


## Replaces the current game with a transferred one. Keeps a backup of the old save.
func import_save(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(SAVE_PATH + ".bak"))
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	reset_state()
	return load_game()


## Short summary of a save for the confirm dialog.
static func save_summary(data: Dictionary) -> String:
	var best := 0.0
	for k in data.get("skills", {}):
		best = maxf(best, float(data["skills"][k]))
	var fl: Dictionary = data.get("flags", {})
	return "%d Gebiete, %d Gold, beste Fähigkeit %d%s" % [int(fl.get("regions_open", 1)), int(data.get("inv", {}).get("gold", 0)), roundi(best), (", Weltenherz-Modus %d" % int(fl.get("ng", 0))) if int(fl.get("ng", 0)) > 0 else ""]


## Old saves keep the hero (skills, gear, gold, titles, pet, house...) but the world starts over.
static func migrate_world(data: Dictionary) -> Dictionary:
	if int(data.get("wv", 1)) >= WORLD_VERSION:
		return data
	var fl: Dictionary = data.get("flags", {}).duplicate()
	for k in fl.keys():
		var ks := str(k)
		for pre in ["rift_", "q_", "wq_", "boss", "chest_", "door_open", "tavern_meal_", "abgrund_", "found_", "town_", "return_",
				"regions_open", "urriss", "sea_captain", "moorstiefel", "quest", "shrine_seen_", "home_offer", "boat_offer"]:
			if ks.begins_with(pre):
				fl.erase(k)
				break
	fl["regions_open"] = 1
	# every rift closed in the old world becomes a talent point
	var old_rifts := 0
	for k in data.get("flags", {}):
		if str(k).begins_with("rift_") and data["flags"][k]:
			old_rifts += 1
	fl["tp_earned"] = int(fl.get("tp_earned", 0)) + old_rifts
	# Corvin's boots and Ysara's fire spell are hero knowledge: keep them
	if data.get("flags", {}).get("moorstiefel", false):
		fl["moorstiefel"] = true
	if data.get("flags", {}).get("quest_arrow", null) != null:
		fl["quest_arrow"] = data["flags"]["quest_arrow"]
	fl["migrated_v2"] = true
	var inv0: Dictionary = data.get("inv", {}).duplicate()
	for k in ["splitter", "schluessel", "seekarte"]:
		inv0.erase(k)
	var out := data.duplicate()
	out["flags"] = fl
	out["inv"] = inv0
	out.erase("explored")
	out["wv"] = WORLD_VERSION
	return out


func load_game() -> bool:
	var path := SAVE_PATH
	if not FileAccess.file_exists(SAVE_PATH):
		if not FileAccess.file_exists(OLD_SAVE_PATH):
			return false
		path = OLD_SAVE_PATH
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	if int(data.get("wv", 1)) < WORLD_VERSION:
		data = migrate_world(data)
		migrated = true
	for k in data.get("skills", {}):
		skills[k] = float(data["skills"][k])
	for k in data.get("inv", {}):
		inv[k] = int(data["inv"][k])
	flags = data.get("flags", {})
	weapon_bonus = int(data.get("weapon_bonus", 0))
	if data.has("explored"):
		var ex := Marshalls.base64_to_raw(str(data["explored"]))
		if ex.size() == EXP_N * EXP_N:
			explored = ex
	var eq = data.get("equip", null)
	if typeof(eq) == TYPE_DICTIONARY:
		equip = {}
		for k in eq:
			equip[k] = str(eq[k])
	hp = clampf(float(data.get("hp", max_hp())), 1.0, max_hp())
	mana = max_mana()
	return true


func new_game() -> void:
	reset_state()
	save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# ------------------------------------------------------------------ audio
func play_sfx(n: String, pitch_var := 0.08) -> void:
	if not _sfx.has(n):
		return
	var p := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	p.stream = _sfx[n]
	p.bus = "Combat" if COMBAT_SFX.has(n) else "Ui"
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func play_music(n: String, _pitch := 1.0) -> void:
	# legacy names
	n = {"music_overworld": "world", "music_dungeon": "dungeon"}.get(n, n)
	if not MUSIC_SETS.has(n):
		return
	if n == _music_name and music_player.playing:
		return
	_music_name = n
	var tracks: Array = MUSIC_SETS[n]
	var pick: String = tracks[randi() % tracks.size()]
	if tracks.has(_music_track) and tracks.size() == 1:
		pick = _music_track
	_crossfade(pick)


func _crossfade(track: String) -> void:
	_music_track = track
	var old := music_player
	var nw: AudioStreamPlayer = _music_players[1] if old == _music_players[0] else _music_players[0]
	nw.stream = load("res://music/%s.ogg" % track)
	nw.volume_db = -40.0
	nw.play()
	music_player = nw
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(nw, "volume_db", MUSIC_VOL, 1.8)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, 1.8)
		tw.chain().tween_callback(old.stop)


func _on_music_finished(p: AudioStreamPlayer) -> void:
	if p != music_player:
		return
	if _music_name == "victory":
		_music_name = "dungeon"
	var tracks: Array = MUSIC_SETS.get(_music_name, ["home"])
	var pick: String = tracks[randi() % tracks.size()]
	if tracks.size() > 1 and pick == _music_track:
		pick = tracks[(tracks.find(pick) + 1) % tracks.size()]
	_crossfade(pick)
