class_name Abyss
## Kapitel VII – Die Abgrundtiefe: handcrafted map behind the Abgrundpforte (where the Urriss was).

const NAME := "abgrund"
const W := 64
const H := 58
const ENEMIES := ["shade:kult", "skeleton:kult", "bear:kult", "wisp:schatten", "golem:riss", "spider:kult"]
## Three cult leaders guard the seals of the gate: [name, kind, tile]
const LIEUTENANTS := [
	["Vael, Hohepriesterin des Kults", "shade", Vector2i(10, 33)],
	["Orsk, der Kettenmeister", "bear", Vector2i(52, 33)],
	["Ilmar, der Seelenbrenner", "skeleton", Vector2i(13, 50)],
]
const BOSS_NAME := "Xal'Vereth, der Hungernde Abgrund"

const CHAPTER := {"title": "Kapitel VII – Der Hungernde Abgrund", "lines": [
	"Das Weltenherz schlägt wieder. Doch der Kult des Abgrunds ist nicht verschwunden. Er ist hinabgestiegen.",
	"Der Schattenkönig war nie sein Herr. Er war nur ein Werkzeug. Hinter dem Kult steht etwas Älteres als die Erstgeborenen:",
	"Xal'Vereth, der Hungernde Abgrund. Ein Wesen aus der Leere, das sich von zerbrochenen Welten nährt.",
	"Drei Kultführer halten die Siegel seiner Kammer. Brich alle drei, dann stell dich dem Abgrund selbst."]}

const EPILOGUE := [
	"Xal'Vereth zerfällt zu schwarzem Staub. Das Flüstern, das seit Zeitaltern unter Aetheria lag, verstummt.",
	"Der Kult des Abgrunds hat seinen Gott verloren. Seine letzten Anhänger fliehen in die Wildnis.",
	"Die sechs Götter wenden sich dir zu. Zum ersten Mal seit der Zersplitterung ist die Leere wirklich besiegt.",
	"ENDE VON KAPITEL VII. Die Abgrundtiefe bleibt offen: Ihre Kultisten kehren zurück, und Xal'Vereth erwacht im Weltenherz-Modus neu."]


static func gen() -> String:
	var g := []
	for y in H:
		var row := []
		row.resize(W)
		row.fill("#")
		g.append(row)
	var rect := func(x0: int, y0: int, x1: int, y1: int, c: String) -> void:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				g[y][x] = c
	# entrance hall + stairs
	rect.call(26, 46, 37, 54, "_")
	g[54][31] = "U"
	g[53][31] = "@"
	# corridor north to the gate hall
	rect.call(30, 38, 33, 45, "_")
	rect.call(22, 30, 41, 37, "_")
	# west wing (Vael)
	rect.call(18, 33, 21, 34, "_")
	rect.call(4, 26, 17, 40, "_")
	# east wing (Orsk)
	rect.call(42, 33, 45, 34, "_")
	rect.call(46, 26, 59, 40, "_")
	# south-west crypt (Ilmar)
	rect.call(21, 49, 25, 50, "_")
	rect.call(6, 44, 20, 54, "_")
	# sealed gate and the way up to the chamber
	rect.call(30, 22, 33, 28, "_")
	rect.call(30, 29, 33, 29, "L")
	# boss chamber with pillars
	rect.call(14, 3, 49, 21, "_")
	for p in [Vector2i(20, 7), Vector2i(43, 7), Vector2i(20, 16), Vector2i(43, 16), Vector2i(26, 11), Vector2i(37, 11)]:
		rect.call(p.x, p.y, p.x + 1, p.y + 1, "#")
	g[9][31] = "B"
	# pillars in the wings
	for p in [Vector2i(8, 29), Vector2i(13, 37), Vector2i(50, 29), Vector2i(55, 37), Vector2i(10, 47), Vector2i(16, 52)]:
		g[p.y][p.x] = "#"
	# torches on the walls above rooms
	for t in [Vector2i(28, 45), Vector2i(35, 45), Vector2i(24, 29), Vector2i(39, 29), Vector2i(7, 25), Vector2i(14, 25),
			Vector2i(49, 25), Vector2i(56, 25), Vector2i(9, 43), Vector2i(17, 43), Vector2i(18, 2), Vector2i(25, 2),
			Vector2i(38, 2), Vector2i(45, 2), Vector2i(31, 2)]:
		if g[t.y][t.x] == "#":
			g[t.y][t.x] = "t"
	# monsters
	for p in [Vector2i(27, 32), Vector2i(36, 35), Vector2i(31, 41), Vector2i(7, 30), Vector2i(14, 30), Vector2i(6, 38),
			Vector2i(49, 31), Vector2i(57, 30), Vector2i(53, 38), Vector2i(9, 52), Vector2i(18, 46), Vector2i(29, 48),
			Vector2i(34, 50), Vector2i(31, 25), Vector2i(16, 18), Vector2i(47, 18), Vector2i(16, 5), Vector2i(47, 5)]:
		g[p.y][p.x] = "r"
	for p in [Vector2i(39, 31), Vector2i(15, 39), Vector2i(48, 39), Vector2i(19, 53)]:
		g[p.y][p.x] = "A"
	# treasure
	for p in [Vector2i(4, 26), Vector2i(59, 26), Vector2i(6, 44), Vector2i(14, 3), Vector2i(49, 3)]:
		g[p.y][p.x] = "c"
	var lines := []
	for row in g:
		lines.append("".join(row))
	return "\n".join(lines)


static func seals() -> int:
	var n := 0
	for i in LIEUTENANTS.size():
		if Game.flags.get("abgrund_lt%d" % i, false):
			n += 1
	return n


static func unlocked() -> bool:
	return Game.flags.get(Story.final_flag(), false)


static func done() -> bool:
	return Game.flags.get("boss7_dead", false)
