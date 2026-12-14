class_name Chronik
## Achievements, titles and the bestiary. Everything lives in Game.flags so it is saved.

## id: [name, description, counter or check, goal, title, gold]
const ACH := [
	["jagd1", "Erste Beute", "Besiege dein erstes Monster.", "kills", 1, "", 20],
	["jagd2", "Jäger", "Besiege 250 Monster.", "kills", 250, "der Jäger", 300],
	["jagd3", "Geißel der Wildnis", "Besiege 2000 Monster.", "kills", 2000, "Geißel der Wildnis", 2000],
	["elite", "Elitenbrecher", "Besiege 30 Elite-Monster.", "elites", 30, "Elitenbrecher", 600],
	["riss1", "Rissschließer", "Schließe deinen ersten Riss.", "rifts", 1, "Rissschließer", 100],
	["riss2", "Hüter der Risse", "Schließe 30 Risse.", "rifts", 30, "Hüter der Risse", 1500],
	["riss3", "Herz von Valdrith", "Schließe alle 60 Risse.", "rifts", 60, "Hüter des Weltenherzens", 5000],
	["boss", "Bezwinger der Tiefe", "Besiege 5 Dungeon-Bosse.", "bosses", 5, "Bezwinger der Tiefe", 1200],
	["quest1", "Hilfsbereit", "Erledige 10 Aufträge.", "quests", 10, "der Hilfsbereite", 250],
	["quest2", "Held des Volkes", "Erledige 50 Aufträge.", "quests", 50, "Held des Volkes", 1500],
	["fisch", "Meisterangler", "Fange 30 Fische.", "fish", 30, "Meisterangler", 400],
	["koch", "Feldkoch", "Koche 20 Mahlzeiten.", "meals", 20, "Feldkoch", 300],
	["zahm1", "Tierfreund", "Zähme dein erstes Tier.", "tames", 1, "Tierfreund", 150],
	["zahm2", "Herr der Bestien", "Zähme 6 Tiere.", "tames", 6, "Herr der Bestien", 1000],
	["juwel", "Juwelier", "Setze 10 Edelsteine in Sockel.", "gems", 10, "Juwelier", 500],
	["craft", "Meister des Handwerks", "Stelle 100 Dinge her.", "crafts", 100, "Handwerksmeister", 800],
	["invasion", "Verteidiger", "Schlage 3 Rissinvasionen zurück.", "invasions", 3, "Verteidiger der Lande", 900],
	["reiter", "Reiter", "Reite zum ersten Mal.", "rides", 1, "der Reiter", 100],
	["set", "Vollendet", "Trage ein vollständiges Set.", "@set", 1, "der Vollendete", 1000],
	["legende", "Legendenträger", "Besitze einen legendären Gegenstand.", "@legend", 1, "Legendenträger", 800],
	["skill50", "Geselle", "Bringe eine Fertigkeit auf 50.", "@skill", 50, "Geselle", 300],
	["skill100", "Großmeister", "Bringe eine Fertigkeit auf 100.", "@skill", 100, "Großmeister", 3000],
	["reich", "Wohlhabend", "Besitze 25 000 Gold.", "@gold", 25000, "der Reiche", 0],
	["ruf", "Ehrenmitglied", "Erreiche den höchsten Rang einer Fraktion.", "@rep", 4, "Ehrenmitglied", 1000],
	["gebiet", "Weltenwanderer", "Schalte 30 Gebiete frei.", "@regions", 30, "Weltenwanderer", 1000],
	["zyklus", "Ewige Wiederkehr", "Beginne den Weltenherz-Modus.", "ng", 1, "Weltenwandler", 2000],
	["tief1", "Rissläufer", "Erreiche Ebene 10 im Endlosen Riss.", "@tower", 10, "Rissläufer", 800],
	["tief2", "Tiefenbezwinger", "Erreiche Ebene 25 im Endlosen Riss.", "@tower", 25, "Tiefenwandler", 2500],
	["tief3", "Ohne Boden", "Erreiche Ebene 50 im Endlosen Riss.", "@tower", 50, "Herr des Endlosen Risses", 8000],
	["fuerst", "Fürstenfall", "Besiege 10 Rissfürsten.", "riftlords", 10, "Fürstentöter", 3000],
	["segen1", "Erwählt", "Erhalte den Segen eines Gottes.", "blessings", 1, "Erwählter", 500],
	["segen6", "Liebling der Götter", "Erhalte alle sechs Göttersegen.", "blessings", 6, "Götterliebling", 4000],
	["seefahrer", "Seebär", "Stich 10-mal mit deinem Boot in See.", "voyages", 10, "Seebär", 600],
	["tiefe", "Herr der Tiefe", "Besiege Nhyra, die Tiefenmutter.", "seaboss", 1, "Bezwinger der Tiefe", 3000],
	["weltboss1", "Riesentöter", "Besiege einen Weltboss.", "worldbosses", 1, "Riesentöter", 800],
	["weltboss10", "Geißel der Giganten", "Besiege 10 Weltbosse.", "worldbosses", 10, "Gigantenbezwinger", 5000],
	["pflicht", "Pflichtbewusst", "Schließe 20 tägliche oder wöchentliche Aufgaben ab.", "tasks", 20, "Unermüdlich", 1500],
	["fest", "Festgänger", "Gewinne 3 Festspiele.", "festivals", 3, "Festgänger", 600],
	["heim", "Sesshaft", "Kaufe dein eigenes Haus in Hollerbrunn.", "home", 1, "Hausherr", 500],
	["gaertner", "Grüner Daumen", "Ernte 10-mal in deinem Kräutergarten.", "harvests", 10, "Gärtner", 800],
	["abgrund", "Bezwinger des Abgrunds", "Besiege Xal'Vereth in Kapitel VII.", "abyss", 1, "Abgrundbezwinger", 5000],
	["rolle", "Schattentänzer", "Weiche 200 Angriffen mit der Ausweichrolle aus.", "dodges", 200, "Schattentänzer", 500],
	["arena", "Champion von Westmark", "Besiege alle fünf Arena-Champions.", "@arena", 5, "Arenachampion", 3000],
	["duell", "Duellant", "Gewinne 5 Duelle gegen Mitspieler.", "duels", 5, "Duellant", 800],
	["handel", "Kaufmann", "Schließe 10 Handel mit Mitspielern ab.", "trades", 10, "Kaufmann", 600],
	["meister", "Meister seines Fachs", "Wähle deine erste Meisterschaft.", "@mastery", 1, "", 1000],
	["bestie", "Gelehrter der Bestien", "Trage 16 Monsterarten ins Bestiarium ein.", "@bestiary", 16, "Gelehrter der Bestien", 1200],
]

## Bestiary: what is known about each monster family.
const LORE := {
	"slime": "Gallertwesen aus feuchten Senken. Langsam, aber zäh.",
	"wolf": "Rudeltiere der Wälder und des Nordens. Zähmbar.",
	"skeleton": "Rastlose Tote, die Knochen nach Eindringlingen werfen.",
	"toad": "Giftkröten der Moore. Spucken Gift. Zähmbar.",
	"wisp": "Irrlichter, Reste zerrissener Magie.",
	"bat": "Höhlenflatterer, schnell und unberechenbar. Zähmbar.",
	"spider": "Riesenspinnen. Ihre Seide ist wertvoll. Zähmbar.",
	"golem": "Steinwächter alter Bauwerke. Tragen Erz im Leib.",
	"scorpion": "Wüstenjäger mit hartem Chitin. Zähmbar.",
	"bear": "Mächtige Bären der Wildnis. Schwer zu zähmen.",
	"shade": "Schatten aus den Rissen. Werfen dunkle Kugeln.",
	"pirate": "Gesetzlose des Splittermeers. Feuern Pistolen auf kurze Distanz.",
	"schiff": "Schwarze Segel. Halten Abstand und feuern Breitseiten.",
	"frost": "Eiswesen des hohen Nordens.",
	"sand": "Sandgeister der Wüste.",
	"riss": "Kreaturen, die direkt aus den Rissen kriechen.",
	"schatten": "Diener der Leere, Vorboten des Kults.",
	"kult": "Fanatiker des Kults des Abgrunds.",
	"keiler": "Wildschweine mit scharfen Hauern. Scharren kurz, dann stürmen sie los. Weich zur Seite aus, dann rennen sie gegen Felsen.",
	"wegelagerer": "Straßenräuber mit Messern. Umkreisen dich und stechen zu. Stehlen Gold, das du dir zurückholen kannst.",
	"schuetze": "Banditen mit Armbrust. Halten Abstand und zielen kurz, bevor sie schießen.",
	"barbar": "Hünen aus den Hügeln. Ihr Bodenstampfer trifft alles im Kreis. Raus aus der roten Zone!",
	"knochenritter": "Untote Ritter mit Schild. Treffer von vorn blockt der Schild. Greif sie von der Seite an.",
	"beschwoerer": "Totenbeschwörer rufen Gerippe und Flatterer. Erledige zuerst den Beschwörer. Schattenmagie zehrt am Mana.",
	"harpyie": "Kreisen über dir und stoßen dann herab. Weich dem Sturzflug aus.",
	"pilzling": "Wandelnde Pilze. Hinterlassen giftige Sporenwolken. Nicht darin stehen bleiben.",
	"borke": "Lebende Bäume. Langsam und zäh. Lassen Wurzeln aus dem Boden brechen, die dich festhalten.",
	"frostgeist": "Eisgeister. Werfen Eissplitter und lösen in der Nähe eine Frostnova aus, die dich verlangsamt.",
	"sandwurm": "Graben sich unter dem Sand an dich heran. Wo der Boden bebt, bricht er hervor. Angreifbar nur, wenn er oben ist.",
	"glutwesen": "Lebendes Feuer. Schleudert Glut, und verwundet hinterlässt es brennenden Boden.",
	"krabbe": "Riesenkrabben mit dickem Panzer. Nach dem Scherenschlag sind sie kurz ungeschützt.",
	"mumie": "Uralte Tote in giftigen Binden. Stehen einmal wieder auf, wenn man sie fällt.",
	"phantom": "Geisterritter. Verschwinden und tauchen hinter dir wieder auf. Schatten zehrt am Mana.",
}
const LORE_STEPS := [10, 50, 150]


static func cnt(key: String) -> int:
	return int(Game.flags.get("cnt", {}).get(key, 0))


static func count(key: String, n := 1) -> void:
	if not Game.flags.has("cnt"):
		Game.flags["cnt"] = {}
	Game.flags["cnt"][key] = cnt(key) + n
	check()


const VARIANT_NAMES := {"frost": "Frostbrut", "sand": "Wüstenbrut", "riss": "Risskreaturen", "schatten": "Schattenbrut", "kult": "Kultisten"}


static func kind_name(kind: String) -> String:
	if VARIANT_NAMES.has(kind):
		return VARIANT_NAMES[kind]
	return str(Enemy.TYPES.get(kind, MonsterAI.TYPES.get(kind, {"name": kind}))["name"])


static func record_kill(kind: String, elite: bool, counts := true) -> void:
	if not Game.flags.has("best"):
		Game.flags["best"] = {}
	var b: Dictionary = Game.flags["best"]
	var before := int(b.get(kind, 0))
	b[kind] = before + 1
	if before == 0:
		Game.toast.emit("Neuer Bestiariumseintrag: %s" % kind_name(kind), Color("c0d0ff"))
	for s in LORE_STEPS:
		if before + 1 == s:
			Game.toast.emit("Bestiarium: %s – Wissen Stufe %d (+%d %% Schaden)" % [kind_name(kind), lore_tier(kind), lore_tier(kind) * 3], Color("c0d0ff"))
	if not counts:
		return
	if not Game.flags.has("cnt"):
		Game.flags["cnt"] = {}
	Game.flags["cnt"]["kills"] = cnt("kills") + 1
	if elite:
		Game.flags["cnt"]["elites"] = cnt("elites") + 1
	if cnt("kills") % 10 == 1 or elite:
		check()


static func record_boss(bname: String) -> void:
	if not Game.flags.has("best_boss"):
		Game.flags["best_boss"] = {}
	Game.flags["best_boss"][bname] = int(Game.flags["best_boss"].get(bname, 0)) + 1


static func kills_of(kind: String) -> int:
	return int(Game.flags.get("best", {}).get(kind, 0))


static func lore_tier(kind: String) -> int:
	var k := kills_of(kind)
	var t := 0
	for s in LORE_STEPS:
		if k >= s:
			t += 1
	return t


## Damage bonus against a monster family you have studied.
static func lore_mult(kind: String) -> float:
	return 1.0 + 0.03 * lore_tier(kind)


static func progress(a: Array) -> int:
	var key: String = a[3]
	match key:
		"@arena":
			return Arena.rank()
		"@mastery":
			return Game.flags.get("mastery_ever", []).size()
		"@set":
			for s in Game.set_counts():
				if int(Game.set_counts()[s]) >= 4:
					return 1
			return 0
		"@legend":
			for k in Game.inv:
				if Items.is_gear(str(k)) and int(Game.inv[k]) > 0 and int(Items.def(str(k)).get("rarity", 0)) == 4:
					return 1
			for s in Game.equip:
				if int(Items.def(str(Game.equip[s])).get("rarity", 0)) == 4:
					return 1
			return 0
		"@skill":
			var m := 0.0
			for s in Game.skills:
				m = maxf(m, float(Game.skills[s]))
			return int(m)
		"@gold":
			return int(Game.inv.get("gold", 0))
		"@rep":
			var r := 0
			for f in Factions.ORDER:
				r = maxi(r, Factions.rank(f))
			return r
		"@regions":
			return int(Game.flags.get("regions_open", 1))
		"@tower":
			return int(Game.flags.get("tower_best", 0))
		"@bestiary":
			return Game.flags.get("best", {}).size()
	return cnt(key)


static func done(id: String) -> bool:
	return Game.flags.get("ach", {}).has(id)


static func check() -> void:
	if not Game.flags.has("ach"):
		Game.flags["ach"] = {}
	for a in ACH:
		if done(a[0]):
			continue
		if progress(a) >= int(a[4]):
			Game.flags["ach"][a[0]] = true
			if int(a[6]) > 0:
				Game.inv["gold"] = int(Game.inv["gold"]) + int(a[6])
			var extra := ""
			if str(a[5]) != "":
				extra = " · Titel „%s“" % a[5]
			Game.toast.emit("Erfolg: %s%s%s" % [a[1], extra, (" · +%d Gold" % a[6]) if int(a[6]) > 0 else ""], Color("ffd060"))
			Game.play_sfx("skill", 0.0)


static func titles() -> Array:
	var out: Array = Game.flags.get("event_titles", []).duplicate() + Mastery.titles()
	for a in ACH:
		if str(a[5]) != "" and done(a[0]):
			out.append(a[5])
	return out


static func title() -> String:
	var t := str(Game.flags.get("title", ""))
	return t if t in titles() else ""
