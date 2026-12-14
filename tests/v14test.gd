extends "res://tests/progtest.gd"
## v1.4 checks: world bosses, daily/weekly + festival, arena, mastery. `-- --test=v14test`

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
	run14()

func run14() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	god = true
	Game.flags["regions_open"] = 12
	main.view.refresh_progress()
	await world_boss()
	await events()
	await arena()
	await mastery()
	print("V14 DONE")
	get_tree().quit()

func world_boss() -> void:
	main.spawn_world_boss("welt_golem")
	var b: Node = main.wboss
	print("wboss ", b.display_name, " hp ", b.max_hp, " info ", main.wboss_info)
	var t: Vector2i = main.world.tile_at(b.position)
	print("boss town '", main.in_town(t, 8), "'")
	tp(t.x, t.y + 4, Vector2.UP)
	await wait(2.5)
	await skip_dialog()
	await shot("w01_worldboss")
	await hud_shot()
	for i in 20:
		if not is_instance_valid(b) or b.hp <= 0:
			break
		b.take_hit(b.max_hp * 0.3, Vector2.ZERO)
		await wait(0.4)
		await skip_dialog()
	await wait(1.0)
	print("worldbosses ", Chronik.cnt("worldbosses"), " info '", main.wboss_info, "' ach ", Chronik.done("weltboss1"))
	for k in ["welt_spinne", "welt_baer", "welt_skorpion"]:
		main.spawn_world_boss(k)
		var b2: Node = main.wboss
		var t2: Vector2i = main.world.tile_at(b2.position)
		tp(t2.x, t2.y + 4, Vector2.UP)
		await wait(2.0)
		await skip_dialog()
		await shot("w02_" + k)
		b2.take_hit(9999999.0, Vector2.ZERO)
		await wait(0.5)
		await skip_dialog()
	print("worldbosses total ", Chronik.cnt("worldbosses"))

func hud_shot() -> void:
	await wait(0.2)

func events() -> void:
	Game.flags["debug_season"] = "winter"
	Events.ensure()
	var d: Array = Events.tasks(false)
	print("daily ", d.map(func(x): return x["text"]))
	print("weekly ", Events.tasks(true).map(func(x): return x["text"]))
	var t0: Dictionary = d[0]
	Chronik.count(str(t0["key"]), int(t0["goal"]))
	var tok0 := Events.tokens()
	print("claim: ", main.claim_task(false, 0), " tokens ", tok0, " -> ", Events.tokens())
	print("claim again: '", main.claim_task(false, 0), "'")
	var mp: Vector2 = main.market_pos()
	var mt: Vector2i = main.world.tile_at(mp)
	tp(mt.x, mt.y + 2, Vector2.UP)
	await wait(0.8)
	await shot("e01_market")
	hud.open_menu("event")
	await wait(0.4)
	await shot("e02_event_tab")
	hud.close_menu()
	main.start_event_game()
	await wait(1.5)
	await shot("e03_snowball")
	for i in 40:
		if main.egame.is_empty():
			break
		for f in main.egame["foes"]:
			if is_instance_valid(f) and not f.is_queued_for_deletion():
				f.take_hit(999.0, Vector2.ZERO)
				break
		await wait(0.35)
	print("festivals ", Chronik.cnt("festivals"), " tokens ", Events.tokens())
	Game.inv["festmarke"] = 40
	print("buy title: ", main.buy_event("title", 25), " titles ", Events.titles())
	print("buy gem: ", main.buy_event("gem", 5), " tokens ", Events.tokens())
	# other season: collect
	Game.flags["debug_season"] = "ernte"
	main.start_event_game()
	await wait(0.3)
	for e in main.entities.get_children():
		if e is Pickup and e.kind == "festgut":
			Game.add_item("festgut", 1)
			e.queue_free()
	await wait(0.6)
	print("collect festivals ", Chronik.cnt("festivals"), " egame ", main.egame)
	Game.flags.erase("debug_season")

func arena() -> void:
	var ap: Vector2 = main.arena_master_pos()
	var at: Vector2i = main.world.tile_at(ap)
	tp(at.x, at.y + 1, Vector2.UP)
	await wait(0.8)
	await shot("a01_master")
	for n in main.npcs:
		if n.npc_id == "arena":
			print("arena npc at ", main.world.tile_at(n.position), " player ", main.world.tile_at(main.player.position), " near ", n.near(main.player.position))
	main.do_interact()
	await wait(0.3)
	print("menu tab ", hud.menu_tab)
	await shot("a02_arena_tab")
	hud.close_menu()
	for i in 5:
		var g0 := int(Game.inv["gold"])
		main.arena_fight(i)
		await wait(1.0)
		if i == 0:
			await shot("a03_fight")
		for e in main.get_enemies():
			if e.has_meta("arena_champ"):
				print("champ ", e.display_name, " hp ", e.max_hp)
				e.take_hit(9999999.0, Vector2.ZERO)
		await wait(0.6)
		print("rank ", Arena.rank(), " gold +", int(Game.inv["gold"]) - g0, " map ", main.map_name)
	main.load_map("world", "stairs")
	await wait(0.5)
	print("back ", main.map_name, " ach arena ", Chronik.done("arena"))

func mastery() -> void:
	var sd0: float = Game.sword_damage()
	var sc0: float = Game.spell_cost()
	print("toggle early: ", Mastery.toggle("schwert"))
	Game.skills["schwert"] = 100.0
	Game.skills["magie"] = 100.0
	Game.skills["bogen"] = 100.0
	var sd1: float = Game.sword_damage()
	print(Mastery.toggle("schwert"))
	print(Mastery.toggle("magie"))
	print(Mastery.toggle("bogen"))
	print("active ", Mastery.active(), " sword ", sd1, " -> ", Game.sword_damage(), " cost ", Game.spell_cost())
	print("titles ", Chronik.titles())
	hud.open_menu("char")
	await wait(0.4)
	await shot("m01_mastery")
	hud.close_menu()
	print(Mastery.toggle("magie"))
	print(Mastery.toggle("bogen"))
	print("active ", Mastery.active(), " ach meister ", Chronik.done("meister"), " sd0 ", sd0, " sc0 ", sc0)
