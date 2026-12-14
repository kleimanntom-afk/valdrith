extends "res://tests/progtest.gd"
## v1.3 checks: own house + tavern games. `-- --test=v13test`

var god := false

func _process(_d: float) -> void:
	if god and main.player and is_instance_valid(main.player):
		Game.hp = Game.max_hp()
		main.player.invuln = 0.5

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run13()

func run13() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	god = true
	await house()
	await tavern()
	print("V13 DONE")
	get_tree().quit()

func house() -> void:
	Game.inv["gold"] = 9000
	var d: Vector2i = main.home_door()
	print("home door ", d)
	tp(d.x, d.y + 1, Vector2.UP)
	await wait(0.6)
	await shot("h01_door")
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	main.do_interact()
	await wait(0.8)
	await skip_dialog()
	print("owned ", Home.owned(), " map ", main.map_name, " gold ", Game.inv["gold"])
	var hp0: float = Game.max_hp()
	Game.flags["boss_dead"] = true
	Game.flags["boss3_dead"] = true
	Game.flags["boss_see_dead"] = true
	main.view.refresh_home()
	print("trophies ", Home.trophy_count(), " hp ", hp0, " -> ", Game.max_hp())
	# storage
	Game.inv["erz"] = 7
	Home.store("erz", 7)
	print("stash erz ", Home.stash().get("erz", 0), " inv erz ", Game.inv["erz"])
	Home.take("erz", 3)
	print("after take inv ", Game.inv["erz"], " stash ", Home.stash().get("erz", 0))
	# garden
	Game.inv["kraeuter"] = 3
	Game.inv["pilze"] = 2
	for i in 2:
		var bt: Vector2i = Home.BED_TILES[i]
		tp(bt.x, bt.y + 1, Vector2.UP)
		await wait(0.2)
		main.do_interact()
		await wait(0.2)
	print("beds ", Home.bed(0), " ", Home.bed(1), " growth ", Home.growth(0))
	if Game.flags.has("garden_0"): Game.flags["garden_0"]["t"] = Time.get_unix_time_from_system() - 5000.0
	if Game.flags.has("garden_1"): Game.flags["garden_1"]["t"] = Time.get_unix_time_from_system() - 300.0
	main.view.refresh_home()
	tp(3, 5, Vector2.UP)
	await wait(0.6)
	await shot("h02_home")
	var k0: int = int(Game.inv.get("kraeuter", 0))
	var bt0: Vector2i = Home.BED_TILES[0]
	tp(bt0.x, bt0.y + 1, Vector2.UP)
	await wait(0.2)
	main.do_interact()
	await wait(0.2)
	print("harvest kraeuter ", k0, " -> ", Game.inv.get("kraeuter", 0), " bed0 empty ", Home.bed(0).is_empty())
	hud.open_menu("stash")
	await wait(0.4)
	await shot("h03_stash")
	hud.close_menu()
	await wait(0.2)
	main.load_map("world", "return")
	await wait(0.5)
	print("back ", main.map_name)

func tavern() -> void:
	var tav_house := ""
	for y in range(150, 320):
		for x in range(150, 320):
			if main.world.get_c(x, y) == "D" and main.house_info("haus-%d-%d" % [x, y])["kind"] == "tavern":
				tav_house = "haus-%d-%d" % [x, y]
				break
		if tav_house != "":
			break
	print("tavern ", tav_house)
	if tav_house == "":
		return
	main.load_map(tav_house, "stairs")
	await wait(0.6)
	await skip_dialog()
	# table at (3,2) -> stand below it
	tp(3, 3, Vector2.UP)
	await wait(0.3)
	main.do_interact()
	await wait(0.4)
	print("menu tab ", hud.menu_tab)
	Game.inv["gold"] = 1000
	var g0: int = int(Game.inv["gold"])
	# dice game
	hud.tav["stake"] = 50
	hud.tav["game"] = "dice"
	hud.tav["pd"] = [6, 6, 6, 6, 2]
	hud.tav["nd"] = [1, 2, 4, 5, 6]
	hud.tav["hold"] = [true, true, true, true, false]
	hud.tav["phase"] = "reroll"
	hud._build_menu()
	await wait(0.3)
	await shot("t01_dice")
	hud._tav_settle(Tavern.compare(Tavern.score([6, 6, 6, 6, 2]), Tavern.score([1, 2, 4, 5, 6])))
	print("dice win gold ", g0, " -> ", Game.inv["gold"], " ", hud.tav["msg"])
	print("ranks ", Tavern.rank_name([3, 3, 3, 3, 3]), ", ", Tavern.rank_name([2, 3, 4, 5, 6]), ", ", Tavern.rank_name([2, 2, 5, 5, 5]), ", ", Tavern.rank_name([1, 1, 4, 4, 6]))
	print("cards solis>umbra ", Tavern.card_vs(["solis", 1], ["umbra", 9]), " gaia9 vs solis2 ", Tavern.card_vs(["gaia", 9], ["solis", 2]), " ferrum>solis ", Tavern.card_vs(["ferrum", 1], ["solis", 9]))
	# a full card game against the NPC
	hud.tav["phase"] = "done"
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var dk := Tavern.deck(rng)
	hud.tav["game"] = "cards"
	hud.tav["ph"] = dk.slice(0, 5)
	hud.tav["nh"] = dk.slice(5, 10)
	hud.tav["round"] = 0
	hud.tav["score"] = [0, 0]
	hud.tav["table"] = []
	hud.tav["phase"] = "cards"
	hud.tav["log"] = []
	hud._npc_lead()
	hud._build_menu()
	await wait(0.3)
	await shot("t02_cards")
	for r in 3:
		hud._play_card(0)
	hud._build_menu()
	await wait(0.3)
	await shot("t03_cards_done")
	print("cards result ", hud.tav["score"], " ", hud.tav["msg"])
	hud.close_menu()
