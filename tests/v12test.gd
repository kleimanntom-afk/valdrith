extends "res://tests/progtest.gd"
## v1.2 checks: `-- --test=v12test`

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run12()

var god := false

func _process(_d: float) -> void:
	if god and main.player and is_instance_valid(main.player):
		Game.hp = Game.max_hp()
		main.player.invuln = 0.5

func kill_all() -> void:
	for e in main.get_enemies():
		if is_instance_valid(e) and e.has_method("take_hit"):
			e.take_hit(999999.0, Vector2.ZERO)
	await wait(0.3)

func at_shrine(g: String) -> void:
	var st: Vector2i = main.shrine_tile(g)
	tp(st.x, st.y + 2, Vector2.UP)
	await wait(0.4)

func run12() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	Game.flags["regions_open"] = 30
	main.view.refresh_progress()
	if not OS.get_cmdline_user_args().has("--only7"):
		await shrines()
	await chapter7()
	print("V12 DONE")
	get_tree().quit()

func shrines() -> void:
	var base_hp: float = Game.max_hp()
	# Solis: waves
	await at_shrine("solis")
	await shot("s01_shrine_solis")
	main.do_interact()
	await wait(0.3)
	await skip_dialog()
	main.do_interact()
	await wait(0.3)
	print("trial ", main.trial.get("g", ""), " wave ", main.trial.get("wave", 0))
	await shot("s02_trial_waves")
	for i in 30:
		if main.trial.is_empty():
			break
		Game.hp = Game.max_hp()
		await kill_all()
		await skip_dialog()
		await wait(0.4)
		print(" t ", main.trial.get("t", -1), " wave ", main.trial.get("wave", -1), " foes ", main.trial.get("foes", []).size(), " enemies ", main.get_enemies().size(), " paused ", get_tree().paused)
	await skip_dialog()
	print("solis blessed ", Shrines.blessed("solis"), " active ", Shrines.active(), " hp ", base_hp, " -> ", Game.max_hp())
	# Gaia: offering, first without materials
	await at_shrine("gaia")
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	main.do_interact()
	print("gaia w/o mats blessed ", Shrines.blessed("gaia"))
	Game.inv["kraeuter"] = 12
	Game.inv["pilze"] = 6
	Game.inv["felle"] = 6
	main.do_interact()
	await wait(0.3)
	await skip_dialog()
	print("gaia blessed ", Shrines.blessed("gaia"), " active ", Shrines.active(), " kraeuter left ", Game.inv["kraeuter"])
	# Ferrum: forge offering
	await at_shrine("ferrum")
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	Game.inv["saebel:3:wolf:q82"] = 1
	main.do_interact()
	await wait(0.3)
	await skip_dialog()
	print("ferrum blessed ", Shrines.blessed("ferrum"))
	# Tempus: race
	await at_shrine("tempus")
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	main.do_interact()
	await wait(0.6)
	await shot("s03_trial_race")
	for s in main.trial.get("stones", []).duplicate():
		main.player.position = s
		await wait(0.25)
	await wait(0.3)
	await skip_dialog()
	print("tempus blessed ", Shrines.blessed("tempus"))
	# Umbra: shadow duel
	await at_shrine("umbra")
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	main.do_interact()
	await wait(0.6)
	await shot("s04_trial_shadow")
	await kill_all()
	await wait(0.5)
	await skip_dialog()
	print("umbra blessed ", Shrines.blessed("umbra"))
	# Aether: storm, fail by walking away first
	await at_shrine("aether")
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	main.do_interact()
	await wait(0.5)
	var st: Vector2i = main.shrine_tile("aether")
	main.player.position = Vector2(st.x * 16 + 8 + 40 * 16, st.y * 16 + 8)
	await wait(0.4)
	print("aether after leaving: trial ", main.trial.is_empty(), " blessed ", Shrines.blessed("aether"))
	await at_shrine("aether")
	main.do_interact()
	await wait(1.5)
	await shot("s05_trial_storm")
	main.trial["t"] = 39.5
	for i in 40:
		if main.trial.is_empty():
			break
		Game.hp = Game.max_hp()
		await wait(0.2)
	await skip_dialog()
	print("aether blessed ", Shrines.blessed("aether"), " count ", Shrines.count(), " ach segen6 ", Chronik.done("segen6"))
	# switch blessing at solis
	await at_shrine("solis")
	main.do_interact()
	print("switched active ", Shrines.active())
	hud.open_menu("rep")
	await wait(0.4)
	await shot("s06_rep_gods")
	await skip_dialog()

func chapter7() -> void:
	god = true
	Game.flags["rift_29"] = true
	Game.hp = 99999
	main.player.invuln = 2.0
	main.view.refresh_progress()
	print("goal: ", main.current_goal())
	var ap: Vector2i = main.abyss_portal_tile()
	tp(ap.x, ap.y + 2, Vector2.UP)
	await wait(0.8)
	await shot("k01_portal")
	main.do_interact()
	await wait(0.8)
	await skip_dialog()
	print("map ", main.map_name, " lvl ", main.map_level, " enemies ", main.count_enemies(), " goal ", main.current_goal())
	await shot("k02_abyss_entry")
	var lts := []
	for e in main.get_enemies():
		if e.has_meta("abgrund_lt"):
			lts.append(e)
	print("lieutenants ", lts.size())
	if lts.size() > 0:
		var l0: Node2D = lts[0]
		tp(int(l0.position.x / 16), int(l0.position.y / 16) + 3, Vector2.UP)
		await wait(0.6)
		await shot("k03_lieutenant")
	for e in lts:
		e.take_hit(9999999.0, Vector2.ZERO)
		await wait(0.2)
	await wait(0.3)
	await skip_dialog()
	print("seals ", Abyss.seals(), " gate L left ", main._find_tile("L"), " goal ", main.current_goal())
	tp(31, 24, Vector2.UP)
	await wait(0.4)
	tp(31, 16, Vector2.UP)
	for i in 20:
		await wait(0.3)
		await skip_dialog()
		if main.boss and main.boss.active:
			break
	print("boss ", main.boss.display_name if main.boss else "none", " hp ", main.boss.max_hp if main.boss else 0.0)
	await shot("k04_boss")
	var b: Node = main.boss
	for ph in 3:
		Game.hp = 99999
		main.player.invuln = 2.0
		for i in 12:
			await wait(0.35)
			await skip_dialog()
			Game.hp = 99999
			main.player.invuln = 2.0
		await shot("k05_phase%d" % (ph + 1))
		if ph < 2 and is_instance_valid(b):
			b.take_hit(b.max_hp * 0.36, Vector2.ZERO)
			await wait(0.2)
			await skip_dialog()
			print("phase ", b.phase)
	if is_instance_valid(b):
		b.take_hit(9999999.0, Vector2.ZERO)
	await wait(0.5)
	await skip_dialog()
	await wait(0.3)
	await skip_dialog()
	print("boss7_dead ", Abyss.done(), " ach ", Chronik.done("abgrund"), " goal ", main.current_goal())
	await shot("k06_victory")
	var up: Vector2i = main._find_tile("U")
	main.player.position = Vector2(up.x * 16 + 8, up.y * 16 - 24)
	await wait(0.3)
	main.player.position = Vector2(up.x * 16 + 8, up.y * 16 + 8)
	await wait(0.8)
	await skip_dialog()
	print("back on ", main.map_name)
