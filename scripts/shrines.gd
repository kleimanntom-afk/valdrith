class_name Shrines
## The six god shrines of Aetheria. Each has a trial; passing it grants a blessing (one active at a time).

const ORDER := ["solis", "gaia", "ferrum", "tempus", "umbra", "aether"]
const GODS := {
	"solis": {"name": "Solis", "title": "Herr des Lichts", "col": Color(1.0, 0.85, 0.4), "region": 4, "trial": "waves",
		"bless": "Segen des Lichts: Leben +10 %, +15 % Schaden gegen Riss-, Schatten- und Kultwesen.",
		"lines": ["Ein warmes Licht füllt den Schrein. „Ich bin Solis. Die Schatten greifen nach meinem Altar.“",
			"„Halte drei Wellen der Finsternis stand, und mein Licht wird dich begleiten.“"]},
	"gaia": {"name": "Gaia", "title": "Mutter der Natur", "col": Color(0.45, 0.95, 0.45), "region": 10, "trial": "offer",
		"bless": "Segen der Natur: Lebensregeneration +1,5 pro Sekunde, doppelte Kräuter und Pilze.",
		"lines": ["Ranken umschlingen den Schrein. „Ich bin Gaia. Wer nimmt, muss auch geben.“",
			"„Bring mir 10 Kräuter, 5 Moorpilze und 5 Felle als Opfer.“"]},
	"ferrum": {"name": "Ferrum", "title": "Meister der Esse", "col": Color(1.0, 0.5, 0.25), "region": 18, "trial": "forge",
		"bless": "Segen der Esse: Rüstung +12 %, Herstellen gelingt 10 % öfter.",
		"lines": ["Funken sprühen aus dem Stein. „Ich bin Ferrum. Zeig mir, was deine Hände schaffen.“",
			"„Opfere mir einen selbst geschmiedeten Gegenstand mit mindestens 70 % Qualität.“"]},
	"tempus": {"name": "Tempus", "title": "Hüter der Zeit", "col": Color(0.55, 0.85, 1.0), "region": 26, "trial": "race",
		"bless": "Segen der Zeit: Tempo +8 %, Spezialattacken laden 15 % schneller.",
		"lines": ["Die Luft am Schrein flimmert. „Ich bin Tempus. Die Zeit wartet auf niemanden.“",
			"„Berühre die vier Zeitsteine, bevor der Sand verronnen ist. 40 Sekunden.“"]},
	"umbra": {"name": "Umbra", "title": "Herrin der Schatten", "col": Color(0.6, 0.4, 0.95), "region": 36, "trial": "shadow",
		"bless": "Segen der Schatten: Kritisch +8 %, Lebensraub 2 % im Nahkampf.",
		"lines": ["Der Schrein verschluckt alles Licht. „Ich bin Umbra. Jeder trägt einen Schatten.“",
			"„Besiege deinen eigenen Schatten in 90 Sekunden.“"]},
	"aether": {"name": "Aether", "title": "Quell aller Magie", "col": Color(0.85, 0.55, 1.0), "region": 46, "trial": "storm",
		"bless": "Segen des Äthers: Zauberkraft +15 %, Manaregeneration +25 %.",
		"lines": ["Runen kreisen um den Schrein. „Ich bin Aether. Rohe Magie ist ein Sturm.“",
			"„Überstehe 40 Sekunden in meinem Äthersturm.“"]},
}


static func blessed(g: String) -> bool:
	return Game.flags.get("bless_" + g, false)


static func active() -> String:
	var g := str(Game.flags.get("blessing", ""))
	return g if blessed(g) else ""


static func is_on(g: String) -> bool:
	return active() == g


static func count() -> int:
	var n := 0
	for g in ORDER:
		if blessed(g):
			n += 1
	return n
