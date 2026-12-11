class_name Npc
extends Entity

var npc_id := ""
var display_name := ""
var t := 0.0

const LOOKS := {
	"elder": {"h": Color("e8e8e8"), "u": Color("7a5a3a"), "U": Color("5a3a22"), "r": Color("3a6a3a"), "y": Color("c8a060")},
	"mage": {"h": Color("2a1a3a"), "u": Color("6a2a9a"), "U": Color("4a1a68"), "r": Color("e8c040"), "y": Color("60d0e8")},
	"merchant": {"h": Color("c87a30"), "u": Color("c8a040"), "U": Color("6a4a22"), "r": Color("3a8a3a"), "y": Color("8a5a2a")},
	"hermit": {"h": Color("8a8a8a"), "u": Color("4a6a3a"), "U": Color("3a4a2a"), "r": Color("6a4a2a"), "y": Color("a03ad0")},
	"hild": {"h": Color("d8d0c0"), "u": Color("5a6a80"), "U": Color("3a4458"), "r": Color("8a5a2a"), "y": Color("3a3a44"), "s": Color("e8c0a0")},
	"omarin": {"h": Color("f0e8d8"), "u": Color("c89040"), "U": Color("8a5a20"), "r": Color("a02a2a"), "y": Color("e8c040"), "s": Color("a06a40")},
	"elva": {"h": Color("c86a30"), "u": Color("3a6a3a"), "U": Color("2a4a2a"), "r": Color("6a4a2a"), "y": Color("8a5a2a")},
	"reinhold": {"h": Color("5a5a5a"), "u": Color("a0a8b8"), "U": Color("6a7080"), "r": Color("8a2a2a"), "y": Color("d0c040")},
	"smith": {"h": Color("3a2a1a"), "u": Color("6a6a76"), "U": Color("3a3a44"), "r": Color("8a5a2a"), "y": Color("3a3a44"), "s": Color("d8a070")},
}
const NAMES := {"hild": "Schmiedin Hild", "omarin": "Omarin der Händler", "elva": "Jägerin Elva", "reinhold": "Waffenmeister Reinhold", "merchant": "Krämerin Lotte", "hermit": "Einsiedler Corvin", "elder": "Ältester Bertolt", "mage": "Ysara die Weberin", "smith": "Schmied Hagen"}


func setup(id: String) -> void:
	npc_id = id
	display_name = NAMES[id]
	tex = Art.sprite("hero_down", LOOKS[id])
	radius = 5.0


func _process(delta: float) -> void:
	t += delta
	bob = -absf(sin(t * 1.5)) * 0.8
	queue_redraw()


func near(p: Vector2) -> bool:
	return p.distance_to(position) < 22.0


func _draw() -> void:
	draw_sprite()
	if main and near(main.player.position):
		var y := -22.0 + sin(t * 5.0) * 1.0
		draw_rect(Rect2(-3, y - 6, 6, 7), Color("1a1424"))
		draw_rect(Rect2(-2, y - 5, 4, 5), Color("ffe060"))
		draw_rect(Rect2(-0.5, y - 4, 1, 2), Color("1a1424"))
		draw_rect(Rect2(-0.5, y - 1.5, 1, 1), Color("1a1424"))


func dialog() -> Array:
	## Returns lines and applies quest effects.
	var f := Game.flags
	match npc_id:
		"elder":
			var n_shards := int(Game.inv.get("splitter", 0))
			if n_shards >= 5:
				return ["Die Krone von Valdrith... vollständig! Ich hätte nie gedacht, dass ich diesen Tag erlebe.",
					"Das Land ist frei. Doch Valdrith ist groß, und seine Gruften sind tief. Zieh weiter, Held, wohin du willst."]
			if f.get("boss2_dead", false):
				return ["%d Splitter vereint! Ich spüre, wie das Land aufatmet." % n_shards,
					"Die übrigen Splitter liegen weit verstreut: bei Kaldor im ewigen Eis des Nordens, bei Zirra in der Wüste des Südens, und beim Schattenkönig.",
					"Besuche die anderen Städte: Eisenwacht, Sandhafen, Tannfurt und Westmark. Dort weiß man mehr. Und nutze die Wegsteine zum Reisen."]
			if f.get("boss_dead", false):
				return ["Du hast Morgrath bezwungen! Ganz Hollerbrunn steht in deiner Schuld.",
					"Doch der Splitter regt sich und zeigt nach Süden: ins Nebelmoor, hinter dem Südtor des Dorfes.",
					"Dort soll ein alter Tempel im Sumpf versunken sein. Der Einsiedler Corvin kennt das Moor wie kein anderer."]
			if not f.get("quest", false):
				f["quest"] = true
				return ["Willkommen in Hollerbrunn, Wanderer.",
					"Einst einte die Krone von Valdrith dieses Land. Dann zerbrach sie in fünf Splitter.",
					"Einen davon hütet Morgrath, der Knochenfürst, tief in der Gruft von Morvenhall im Nordosten.",
					"Seit er erwacht ist, streifen Wölfe und Untote durch das Tal. Hol den Splitter zurück!",
					"Sprich mit Schmied Hagen und mit Ysara. Sie können dir helfen."]
			return ["Die Gruft liegt hinter der Brücke im Nordosten, in den Bergen.",
				"Werde stärker, bevor du Morgrath gegenübertrittst. Alles, was du tust, schult deine Fähigkeiten."]
		"smith":
			if not f.get("smith_talk", false):
				f["smith_talk"] = true
				Game.add_item("holz", 3)
				return ["Ah, ein neues Gesicht! Ich bin Hagen.",
					"An der Werkbank neben mir kannst du Pfeile schnitzen, Tränke brauen und deine Klinge schmieden.",
					"Holz bekommst du, wenn du mit dem Schwert auf Holzstapel schlägst. Erz findest du in den glitzernden Felsen der Berge.",
					"Hier, nimm etwas Holz für den Anfang. Je öfter du etwas tust, desto besser wirst du darin."]
			return ["Übung macht den Meister! Dein Handwerk wächst mit jedem Stück, das du herstellst.",
				"Für eine schärfere Klinge brauchst du 3 Erz und 1 Holz."]
		"mage":
			if f.get("feuerball", false):
				return ["Die Flamme folgt deinem Willen. Je öfter du zauberst, desto stärker wird sie.",
					"Mana sammelt sich mit der Zeit von selbst."]
			if Game.inv["kraeuter"] >= 3:
				Game.inv["kraeuter"] -= 3
				f["feuerball"] = true
				Game.play_sfx("victory", 0.0)
				return ["Ah, Blaukraut! Genau das brauche ich für das Ritual.",
					"Halte still... Spürst du die Wärme in deinen Händen?",
					"Du beherrschst nun den FEUERBALL! Nutze den Magie-Knopf."]
			return ["Ich bin Ysara. Ich webe die Fäden der Magie.",
				"Bring mir 3 Blaukräuter, dann lehre ich dich den Feuerball. Sie wachsen im Wald und auf den Wiesen.",
				"Du hast %d von 3." % Game.inv["kraeuter"]]
		"hild":
			f["hild_talk"] = true
			return ["Willkommen in Eisenwacht, Fremder. Hier oben überlebt nur, wer gutes Eisen trägt.",
				"Ich schmiede Stahl und Mithril. Und tief im Eis, im Nordosten, wacht Kaldor über einen Splitter der Krone.",
				"Seine Frostklinge ist berühmt. Wer sie ihm abnimmt, braucht keine andere Waffe mehr. Sprich mich wieder an, um zu handeln."]
		"omarin":
			f["omarin_talk"] = true
			return ["Sandhafen grüßt dich! Omarin handelt mit allem, was funkelt und zaubert.",
				"Stäbe, Roben, Amulette... Die Seherin Zirra hat sich in einer Gruft der Wüste verschanzt. Sie hütet einen Kronensplitter.",
				"Bring mir Gold, und ich mache dich mächtig. Sprich mich wieder an, um zu handeln."]
		"elva":
			f["elva_talk"] = true
			return ["Psst, du verscheuchst das Wild. Ich bin Elva, Jägerin von Tannfurt.",
				"Ich verkaufe Bögen und Lederzeug. Felle kaufe ich dir gerne ab.",
				"Am Wegstein mitten im Ort kannst du zu jedem Ort reisen, den du schon kennst."]
		"reinhold":
			f["reinhold_talk"] = true
			return ["Westmark, das letzte Bollwerk. Ich bin Reinhold, Waffenmeister des Königs, der nicht mehr ist.",
				"Der Schattenkönig hält den letzten Splitter. Seine Festung liegt irgendwo in den dunklen Landen.",
				"Ohne Runen- oder Drachenstahl brauchst du gar nicht erst anzuklopfen. Sprich mich wieder an, um zu handeln."]
		"merchant":
			f["merchant_talk"] = true
			return ["Willkommen in Lottes Laden! Tränke, Pfeile, Lederzeug... und für die feinen Herrschaften ein Ring des Mondes.",
				"Ich kaufe auch alles, was du draußen findest: Holz, Erz, Felle, Kräuter und Ausrüstung."]
		"hermit":
			if f.get("moorstiefel", false):
				return ["Mit den Moorstiefeln trägt dich der flache Sumpf. Der Tempel liegt im Südosten auf der Insel.",
					"Hüte dich vor Ulgra. Sie verschwindet und taucht plötzlich hinter dir wieder auf."]
			if Game.inv.get("pilze", 0) >= 5:
				Game.inv["pilze"] -= 5
				f["moorstiefel"] = true
				Game.play_sfx("victory", 0.0)
				return ["Fünf Moorpilze! Daraus koche ich mir einen Wintervorrat.",
					"Hier, nimm meine alten MOORSTIEFEL. Damit kannst du durch flaches Sumpfwasser waten.",
					"Der versunkene Tempel liegt auf der Insel im Südosten. Dort haust Ulgra, die Moorhexe."]
			return ["Besuch? Hier draußen? Ich bin Corvin. Seit Jahren lebe ich im Nebelmoor.",
				"Die Insel im Südosten erreichst du nur durch den Sumpf. Mit nackten Füßen versinkst du darin.",
				"Bring mir 5 Moorpilze, die violetten. Dann gebe ich dir meine Moorstiefel. Du hast %d." % Game.inv.get("pilze", 0)]
	return ["..."]
