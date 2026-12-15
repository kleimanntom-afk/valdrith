class_name Mastery
## Meisterschaft: a skill at 100 can be turned into a specialization with its own perk and title.
## At most MAX_ACTIVE masteries are active at once; switching is free.

const MAX_ACTIVE := 2
const LIST := {
	"schwert": ["Klingenmeister", "+15 % Schwertschaden, +5 % kritische Treffer"],
	"bogen": ["Meisterschütze", "+15 % Bogenschaden, 25 % Chance, keinen Pfeil zu verbrauchen"],
	"magie": ["Erzmagier", "+15 % Zauberschaden, Zauber kosten 25 % weniger Mana"],
	"parieren": ["Schildwall", "+10 % Blockchance, +10 % Rüstung"],
	"heilkunde": ["Lebensquell", "Heiltränke heilen 50 % mehr"],
	"zaehigkeit": ["Unbeugsam", "+15 % maximales Leben"],
	"handwerk": ["Meisterhandwerker", "+15 % Erfolgschance beim Herstellen"],
	"schmieden": ["Großschmied", "Geschmiedete Ausrüstung hat immer mindestens 50 % Qualität"],
	"holzfaellen": ["Waldmeister", "Doppelter Holzertrag"],
	"bergbau": ["Erzmeister", "Doppelter Erzertrag, mehr Edelsteine"],
	"angeln": ["Meisterangler", "Fische entkommen nie, Riesenhechte dreimal so oft"],
	"kochen": ["Meisterkoch", "Mahlzeiten wirken doppelt so lange"],
	"tierkunde": ["Bestienmeister", "Dein Gefährte macht 30 % mehr Schaden"],
	"landwirtschaft": ["Großbauer", "Doppelte Ernte auf deinem Hof"],
}


static func ready(s: String) -> bool:
	return float(Game.skills.get(s, 0.0)) >= 99.95


static func active() -> Array:
	var a: Array = Game.flags.get("mastery", [])
	return a


static func on(s: String) -> bool:
	return active().has(s)


static func toggle(s: String) -> String:
	var a: Array = active().duplicate()
	if a.has(s):
		a.erase(s)
		Game.flags["mastery"] = a
		return "%s ruht." % LIST[s][0]
	if not ready(s):
		return "Erst bei %s 100 möglich." % Game.SKILL_NAMES[s]
	if a.size() >= MAX_ACTIVE:
		return "Höchstens %d Meisterschaften gleichzeitig. Lege erst eine ab." % MAX_ACTIVE
	a.append(s)
	Game.flags["mastery"] = a
	var ever: Array = Game.flags.get("mastery_ever", [])
	if not ever.has(s):
		ever.append(s)
		Game.flags["mastery_ever"] = ever
		Chronik.check()
	return "Du bist jetzt %s! %s." % [LIST[s][0], LIST[s][1]]


## Titles earned by every mastery ever taken.
static func titles() -> Array:
	var out: Array = []
	for s in Game.flags.get("mastery_ever", []):
		if LIST.has(s):
			out.append(LIST[s][0])
	return out
