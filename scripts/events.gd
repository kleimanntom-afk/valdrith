class_name Events
## Daily and weekly tasks + seasonal festivals (by the real calendar).

## [counter, text with %d, min goal, max goal]
const DAILY_POOL := [
	["kills", "Besiege %d Monster", 25, 50],
	["elites", "Besiege %d Elite-Monster", 2, 4],
	["crafts", "Stelle %d Gegenstände her", 3, 6],
	["fish", "Fange %d Fische", 3, 6],
	["meals", "Koche %d Mahlzeiten", 1, 3],
	["quests", "Erledige %d Aufträge", 1, 2],
	["tavern_wins", "Gewinne %d Spiele in der Taverne", 1, 3],
	["harvests", "Ernte %d-mal im Kräutergarten", 1, 2],
]
const WEEKLY_POOL := [
	["kills", "Besiege %d Monster", 250, 400],
	["elites", "Besiege %d Elite-Monster", 15, 25],
	["worldbosses", "Besiege %d Weltboss", 1, 1],
	["invasions", "Schlage %d Rissinvasionen zurück", 1, 2],
	["crafts", "Stelle %d Gegenstände her", 20, 30],
	["riftlords", "Besiege %d Rissfürsten im Endlosen Riss", 1, 2],
	["voyages", "Stich %d-mal in See", 2, 4],
]

## Festivals: month -> season id
const SEASON_OF := {12: "winter", 1: "winter", 2: "winter", 3: "bluete", 4: "bluete", 5: "bluete",
	6: "sonne", 7: "sonne", 8: "sonne", 9: "ernte", 10: "ernte", 11: "ernte"}
const SEASONS := {
	"winter": {"name": "Wintermarkt", "npc": "Marktfrau Holle", "game": "Schneemann-Schlacht", "title": "Winterkind",
		"intro": "Der Wintermarkt ist da! Glühwein, Lebkuchen und eine Schneemann-Schlacht. Wer 15 Schneemänner umwirft, bekommt Festmarken.",
		"col": Color(0.75, 0.9, 1.0)},
	"bluete": {"name": "Blütenfest", "npc": "Gärtnerin Rosmarie", "game": "Blütenjagd", "title": "Blütenkind",
		"intro": "Das Blütenfest beginnt! Sammle die Festblüten rund um Hollerbrunn, bevor sie verwelken.",
		"col": Color(1.0, 0.75, 0.9)},
	"sonne": {"name": "Sonnwendfest", "npc": "Feuerwirt Brann", "game": "Sonnensteinjagd", "title": "Sonnenkind",
		"intro": "Sonnwende! Überall glühen Sonnensteine. Sammle sie, bevor die Sonne untergeht.",
		"col": Color(1.0, 0.85, 0.45)},
	"ernte": {"name": "Erntefest", "npc": "Bauer Gernot", "game": "Kürbisjagd", "title": "Erntekönig",
		"intro": "Erntefest in Hollerbrunn! Die Kürbisse sind vom Wagen gerollt – sammle sie ein.",
		"col": Color(1.0, 0.65, 0.3)},
}
## token shop: [item, price in Festmarken]
const SHOP := [["essenz5", 3], ["gem", 5], ["set", 14], ["title", 25]]


static func _date() -> Dictionary:
	if Game.flags.has("debug_date"):
		return Game.flags["debug_date"]
	return Time.get_date_dict_from_system()


static func day_id() -> String:
	var d := _date()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


static func week_id() -> String:
	var d := _date()
	var unix := Time.get_unix_time_from_datetime_dict({"year": d["year"], "month": d["month"], "day": d["day"], "hour": 12})
	# weeks start on Monday (1970-01-01 was a Thursday)
	return "w%d" % int(floor((unix / 86400.0 + 3.0) / 7.0))


static func season() -> String:
	if Game.flags.has("debug_season"):
		return str(Game.flags["debug_season"])
	return SEASON_OF[int(_date()["month"])]


static func _make(pool: Array, n: int, seed_s: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_s)
	var picks := []
	var idx := range(pool.size())
	for i in n:
		var j: int = idx[rng.randi_range(0, idx.size() - 1)]
		idx.erase(j)
		var p: Array = pool[j]
		var goal := rng.randi_range(int(p[2]), int(p[3]))
		picks.append({"key": p[0], "goal": goal, "base": Chronik.cnt(str(p[0])), "text": str(p[1]) % goal, "claimed": false})
	return picks


## Rolls new tasks when the day / week changed.
static func ensure() -> void:
	var d := day_id()
	if str(Game.flags.get("daily", {}).get("id", "")) != d:
		Game.flags["daily"] = {"id": d, "tasks": _make(DAILY_POOL, 3, "d" + d)}
	var w := week_id()
	if str(Game.flags.get("weekly", {}).get("id", "")) != w:
		Game.flags["weekly"] = {"id": w, "tasks": _make(WEEKLY_POOL, 2, "w" + w)}


static func progress(t: Dictionary) -> int:
	return mini(int(t["goal"]), Chronik.cnt(str(t["key"])) - int(t["base"]))


static func tasks(weekly: bool) -> Array:
	ensure()
	return Game.flags["weekly" if weekly else "daily"]["tasks"]


static func open_count() -> int:
	var n := 0
	for w in [false, true]:
		for t in tasks(w):
			if not t["claimed"] and progress(t) >= int(t["goal"]):
				n += 1
	return n


static func tokens() -> int:
	return int(Game.inv.get("festmarke", 0))


static func titles() -> Array:
	return Game.flags.get("event_titles", [])
