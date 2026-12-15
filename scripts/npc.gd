class_name Npc
extends Entity

var npc_id := ""
var display_name := ""
var t := 0.0
## wandering quest NPCs ("w<k>")
var region_k := -1
var quest := {}
var home := Vector2.ZERO
var following := false
var stuck_t := 0.0
var hurt_cd := 0.0
var moving := false
var seed_i := 0

const LOOKS := {
	"elder": {"h": Color("e8e8e8"), "u": Color("7a5a3a"), "U": Color("5a3a22"), "r": Color("3a6a3a"), "y": Color("c8a060")},
	"mage": {"h": Color("2a1a3a"), "u": Color("6a2a9a"), "U": Color("4a1a68"), "r": Color("e8c040"), "y": Color("60d0e8")},
	"merchant": {"h": Color("c87a30"), "u": Color("c8a040"), "U": Color("6a4a22"), "r": Color("3a8a3a"), "y": Color("8a5a2a")},
	"hermit": {"h": Color("8a8a8a"), "u": Color("4a6a3a"), "U": Color("3a4a2a"), "r": Color("6a4a2a"), "y": Color("a03ad0")},
	"hild": {"h": Color("d8d0c0"), "u": Color("5a6a80"), "U": Color("3a4458"), "r": Color("8a5a2a"), "y": Color("3a3a44"), "s": Color("e8c0a0")},
	"omarin": {"h": Color("f0e8d8"), "u": Color("c89040"), "U": Color("8a5a20"), "r": Color("a02a2a"), "y": Color("e8c040"), "s": Color("a06a40")},
	"elva": {"h": Color("c86a30"), "u": Color("3a6a3a"), "U": Color("2a4a2a"), "r": Color("6a4a2a"), "y": Color("8a5a2a")},
	"reinhold": {"h": Color("5a5a5a"), "u": Color("a0a8b8"), "U": Color("6a7080"), "r": Color("8a2a2a"), "y": Color("d0c040")},
	"runa": {"h": Color("e8e0d0"), "u": Color("8aa0b8"), "U": Color("4a5a70"), "r": Color("6a4a2a"), "y": Color("e8f0ff")},
	"kasimir": {"h": Color("3a3a3a"), "u": Color("3a2a5a"), "U": Color("2a1a3a"), "r": Color("c0a040"), "y": Color("a080ff")},
	"berta": {"h": Color("a0a0a0"), "u": Color("5a7a4a"), "U": Color("3a4a2a"), "r": Color("8a6a3a"), "y": Color("80c060")},
	"tarek": {"h": Color("2a1a10"), "u": Color("8a3a20"), "U": Color("4a2010"), "r": Color("3a3a3a"), "y": Color("ff9040"), "s": Color("a06a40")},
	"jorin": {"h": Color("c8a040"), "u": Color("6a5a3a"), "U": Color("3a3020"), "r": Color("2a6a8a"), "y": Color("e0c080")},
	"smith": {"h": Color("3a2a1a"), "u": Color("6a6a76"), "U": Color("3a3a44"), "r": Color("8a5a2a"), "y": Color("3a3a44"), "s": Color("d8a070")},
}
const NAMES := {"hild": "Schmiedin Hild", "omarin": "Omarin der Händler", "elva": "Jägerin Elva", "reinhold": "Waffenmeister Reinhold", "merchant": "Krämerin Lotte", "hermit": "Einsiedler Corvin", "elder": "Ältester Bertolt", "mage": "Ysara die Weberin", "smith": "Schmied Hagen",
	"runa": "Pelzhändlerin Runa", "kasimir": "Runenschreiber Kasimir", "berta": "Kräuterfrau Berta", "tarek": "Glutschmied Tarek", "jorin": "Reisehändler Jorin"}


func setup(id: String) -> void:
	npc_id = id
	display_name = NAMES[id]
	tex = Art.sprite("hero_down", LOOKS[id])
	radius = 5.0


func setup_resident(nm: String, h: int) -> void:
	npc_id = "resident"
	display_name = nm
	seed_i = h
	tex = Art.sprite("hero_down", LOOKS["merchant"])
	radius = 5.0
	var tints := [Color(1.0, 0.9, 0.75), Color(0.85, 0.9, 1.0), Color(0.9, 1.0, 0.8), Color(1.05, 0.85, 0.85)]
	quest = {"body": h % 4, "tint": tints[(h / 5) % tints.size()]}


func setup_special(id: String, nm: String) -> void:
	npc_id = id
	display_name = nm
	tex = Art.sprite("hero_down", LOOKS["reinhold"])
	radius = 5.0


func setup_market(nm: String) -> void:
	npc_id = "markt"
	display_name = nm
	tex = Art.sprite("hero_down", LOOKS["merchant"])
	radius = 5.0


func setup_wanderer(k: int, q: Dictionary, pos: Vector2) -> void:
	npc_id = "w%d" % k
	region_k = k
	quest = q
	display_name = str(q["name"])
	tex = Art.sprite("hero_down", LOOKS["merchant"])
	radius = 4.0
	position = pos
	home = pos
	max_hp = 60.0 + 14.0 * float(q["lvl"])
	hp = max_hp


func _process(delta: float) -> void:
	t += delta
	hurt_cd = maxf(0.0, hurt_cd - delta)
	tick_common(delta)
	moving = false
	if following and main:
		var to_p: Vector2 = main.player.position - position
		var d := to_p.length()
		if d > 22.0:
			var blocked := move(to_p.normalized() * minf(95.0, 40.0 + d) * delta)
			moving = true
			flip = to_p.x < 0.0
			stuck_t = stuck_t + delta if blocked else maxf(0.0, stuck_t - delta)
			# lost or stuck: catch up behind the player
			if stuck_t > 2.0 or d > 200.0:
				stuck_t = 0.0
				position = main.player.position - main.player.facing * 14.0
	elif main and npc_id == "wache":
		SafeZone.guard_tick(self, delta)
	elif main and npc_id != "" and not main.map_name.begins_with("arena"):
		_idle_walk(delta)
	bob = -absf(sin(t * (9.0 if moving else 1.5))) * (1.2 if moving else 0.8)
	queue_redraw()


# ------------------------------------------------------------------ v2.2 idle life
var _goal := Vector2.ZERO
var _wait := -1.0
var _route: Array = []
var _route_i := 0


## Town folk take a few steps now and then and return; wandering quest NPCs walk a small route.
func _idle_walk(delta: float) -> void:
	if home == Vector2.ZERO:
		home = position
	if _wait < 0.0:
		_wait = randf_range(1.0, 6.0)
	var p: Vector2 = main.player.position
	# stand still and face the hero while he is close (talking, shopping)
	if p.distance_to(position) < 34.0:
		flip = p.x < position.x
		_goal = Vector2.ZERO
		return
	if _goal == Vector2.ZERO:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = randf_range(3.0, 9.0)
		if region_k >= 0:
			if _route.is_empty():
				_make_route()
			_route_i = (_route_i + 1) % maxi(1, _route.size())
			_goal = _route[_route_i] if not _route.is_empty() else home
		else:
			# a few steps around the own spot, then back home
			if position.distance_to(home) > 6.0:
				_goal = home
			else:
				var ang := randf() * TAU
				_goal = home + Vector2(cos(ang), sin(ang)) * randf_range(10.0, 26.0)
		var gt: Vector2i = main.world.tile_at(_goal)
		if main.world.blocked(_goal, radius) or main.world.get_c(gt.x, gt.y) == "D" or main.world.get_c(gt.x, gt.y - 1) == "D" or main.world.get_c(gt.x, gt.y + 1) == "D":
			_goal = Vector2.ZERO
			return
	var to := _goal - position
	if to.length() < 2.0:
		_goal = Vector2.ZERO
		return
	var spd := 26.0 if region_k < 0 else 32.0
	var blocked := move(to.normalized() * spd * delta)
	moving = true
	flip = to.x < 0.0
	if blocked:
		stuck_t += delta
		if stuck_t > 1.2:
			stuck_t = 0.0
			_goal = Vector2.ZERO
	else:
		stuck_t = 0.0


func _make_route() -> void:
	_route = [home]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(npc_id)
	for i in 3:
		for tries in 12:
			var ang := rng.randf() * TAU
			var c := home + Vector2(cos(ang), sin(ang)) * rng.randf_range(60.0, 140.0)
			if not main.world.blocked(c, radius):
				_route.append(c)
				break


## Escorted NPCs can be hurt by monsters.
func take_hit(dmg: float, _kb: Vector2, _crit := false) -> void:
	if not following or hurt_cd > 0.0 or hp <= 0.0:
		return
	hurt_cd = 0.6
	hp -= dmg
	flash = 0.2
	if main:
		main.fx.text(position + Vector2(0, -20), str(int(ceil(dmg))), Color("ff8080"))
		if hp <= 0.0:
			main.escort_failed(self)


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
	if region_k >= 0:
		return main.wanderer_dialog(self)
	if npc_id == "resident":
		return main.resident_dialog(self)
	if npc_id == "wache":
		var lines := [
			"Innerhalb der Palisaden bist du sicher. Kein Ungeheuer kommt an uns vorbei.",
			"Halte die Augen offen da draußen. Hier drinnen passen wir auf dich auf.",
			"Seit die Risse aufbrachen, stehen wir Tag und Nacht am Tor.",
		]
		return [lines[seed_i % lines.size()]]
	var f := Game.flags
	match npc_id:
		"elder":
			var n_shards := int(Game.inv.get("splitter", 0))
			if n_shards >= 5:
				return ["Alle fünf Splitter des Weltenherzens! Ich hätte nie gedacht, dass ich diesen Tag erlebe.",
					"Trag sie zum Urriss in den Schattenlanden. Nur dort kann das Herz neu schlagen."]
			if f.get("boss2_dead", false):
				return ["%d Splitter vereint! Ich spüre, wie das Land aufatmet." % n_shards,
					"Die übrigen Splitter liegen weit verstreut: bei Zirra in der Wüste, bei Kaldor im Frostthron und beim Schattenkönig.",
					"Folge den Rissen. Jeder Riss, den du schließt, öffnet ein neues Gebiet. Ziel: " + main.current_goal()]
			if f.get("boss_dead", false):
				return ["Du hast Morgrath bezwungen! Ganz Hollerbrunn steht in deiner Schuld.",
					"Doch der Splitter regt sich und zeigt ins Nebelmoor. Dort soll Ulgra den zweiten hüten.",
					"Dort soll ein alter Tempel im Sumpf versunken sein. Der Einsiedler Corvin kennt das Moor wie kein anderer."]
			if not f.get("quest", false):
				f["quest"] = true
				return ["Willkommen in Hollerbrunn, Wanderer. Ich bin Bertolt.",
					"Vor Zeitaltern schlug das Weltenherz, die Quelle aller Magie. In der Großen Zersplitterung zerbrach es.",
					"Seitdem reißen Risse die Welt auf. Violette Schleier sperren die Wege zwischen den Gebieten.",
					"Schließ den Riss hier im Hollerbrunner Tal. Dann löst sich der erste Schleier, und der Weg wird frei.",
					"Fünf große Splitter des Herzens hüten finstere Wesen. Morgrath sitzt in der Gruft von Morvenhall.",
					"Sprich mit Schmied Hagen und mit Ysara. Und schau ins Menü unter Aufträge: Die Fraktionen zahlen gut."]
			return ["Ziel: " + main.current_goal(),
				"Werde stärker, bevor du die Wächter der Risse forderst. Alles, was du tust, schult deine Fähigkeiten."]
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
					"Du beherrschst nun den FEUERBALL! Nutze den Magie-Knopf.",
					"Weitere Zauber lernst du über Schriftrollen an der Werkbank: Frostlanze, Kettenblitz, Heilung und Feuersturm."]
			return ["Ich bin Ysara. Ich webe die Fäden der Magie.",
				"Bring mir 3 Blaukräuter, dann lehre ich dich den Feuerball. Sie wachsen im Wald und auf den Wiesen.",
				"Du hast %d von 3." % Game.inv["kraeuter"]]
		"hild":
			f["hild_talk"] = true
			return ["Willkommen in Eisenwacht, Fremder. Hier oben überlebt nur, wer gutes Eisen trägt.",
				"Ich schmiede Stahl und Mithril. Und tief im Eis, im Nordosten, wacht Kaldor im Frostthron über einen Splitter des Weltenherzens.",
				"Seine Frostklinge ist berühmt. Wer sie ihm abnimmt, braucht keine andere Waffe mehr. Sprich mich wieder an, um zu handeln."]
		"omarin":
			f["omarin_talk"] = true
			return ["Sandhafen grüßt dich! Omarin handelt mit allem, was funkelt und zaubert.",
				"Stäbe, Roben, Amulette... Die Seherin Zirra hat sich in einer Gruft der Wüste verschanzt. Sie hütet einen Splitter des Weltenherzens.",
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
		"runa":
			f["runa_talk"] = true
			return ["Willkommen in Frostheim! Ohne gutes Fell erfrierst du hier oben in einer Nacht.",
				"Ich handle mit Pelzen, schwerem Eisen und Frostpfeilen. Die Eisriesen im Norden sind zäh, also rüste dich gut.",
				"Sprich mich wieder an, um zu handeln."]
		"kasimir":
			f["kasimir_talk"] = true
			return ["Rabenfels... die Raben hier oben flüstern Runen, wenn man genau hinhört. Ich bin Kasimir.",
				"Ich schreibe Runen auf Stäbe und Roben. Der Arkane Zirkel kauft bei mir, und der Kult wüsste gern, wo ich wohne.",
				"Sprich mich wieder an, um zu handeln."]
		"berta":
			f["berta_talk"] = true
			return ["Na, du siehst blass aus, Kind. Ich bin Berta, die Kräuterfrau von Moorwacht.",
				"Im Moor wächst alles, was heilt, und alles, was tötet. Meine Tränke und Giftpfeile sind die besten im Süden.",
				"Sprich mich wieder an, um zu handeln."]
		"tarek":
			f["tarek_talk"] = true
			return ["Spürst du die Hitze? Glutstein steht auf einem schlafenden Vulkan. Ich bin Tarek.",
				"In meiner Esse brennt Feuer aus der Tiefe. Damit schmiede ich Klingen, die Stahl wie Butter schneiden.",
				"Sprich mich wieder an, um zu handeln."]
		"jorin":
			f["jorin_talk"] = true
			return ["Jorin, Reisehändler, zu Diensten! Ich war schon überall, wo der Riss noch nicht war.",
				"Angeln, Zügel, Fackeln, feine Bögen und Leder für lange Wege. Lindenau ist mein Lieblingsplatz, mitten in der Welt.",
				"Sprich mich wieder an, um zu handeln."]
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
