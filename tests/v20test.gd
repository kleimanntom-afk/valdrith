extends "res://tests/progtest.gd"
## v2.0: big world, new monsters, elements, talents. `-- --test=v20test`
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	go20()


func go20() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	print("world ", main.wdata["w"], "x", main.wdata["h"], " regions ", main.regions.size(), " towns ", main.wdata["towns"].size(), " dungeons ", main.wdata["dungeons"].size())
	Game.flags["regions_open"] = 60
	main.update_locks()
	# monster line-up in an open meadow (region 1)
	var c: Array = main.regions[1]["center"]
	tp(int(c[0]), int(c[1]))
	await wait(0.5)
	for e in main.get_enemies():
		e.queue_free()
	var kinds: Array = MonsterAI.TYPES.keys()
	var mons: Array = []
	for i in kinds.size():
		var p: Vector2 = main.player.position + Vector2((i % 5 - 2) * 34, -60 + (i / 5) * 34)
		var m: Enemy = main.spawn_enemy(kinds[i], p, 10, "")
		m.cfg["aggro"] = 0.0
		mons.append(m)
	main.player.position += Vector2(0, 70)
	await wait(1.2)
	await shot("v20_lineup")
	# let them all fight for a while (hero cannot die)
	for m in mons:
		if is_instance_valid(m):
			m.cfg["aggro"] = 300.0
	Game.skills["zaehigkeit"] = 100.0
	Game.flags["debug_god"] = true
	var t0 := Time.get_ticks_msec()
	var shots := 0
	while Time.get_ticks_msec() - t0 < 9000:
		Game.hp = Game.max_hp()
		main.player.invuln = 0.0
		await wait(0.1)
		if int((Time.get_ticks_msec() - t0) / 100) % 10 == 0:
			var ds := []
			for m in mons:
				ds.append(int(m.position.distance_to(main.player.position)) if is_instance_valid(m) else -1)
			print("t ", Time.get_ticks_msec() - t0, " ", ds, " p ", main.player.position)
		if shots < 3 and Time.get_ticks_msec() - t0 > 1500 + shots * 2500:
			await shot("v20_fight%d" % shots)
			shots += 1
	Game.flags.erase("debug_god")
	print("burn ", main.player.burn_t, " poison ", main.player.poison_t, " slow ", main.player.slow_t, " hazards ", main.hazards.size())
	print("enemies before kill ", main.get_enemies().size(), " ", main.get_enemies().map(func(x): return x.kind))
	# kill them all (mummy revives once)
	var alive := 0
	for pass_i in 3:
		for m in main.get_enemies():
			if is_instance_valid(m):
				m.burrowed = false
				m.ai = ""
				m.take_hit(99999.0, Vector2.ZERO)
		await wait(0.3)
	for m in main.get_enemies():
		if is_instance_valid(m) and m.hp > 0:
			alive += 1
	print("alive after kill ", alive, " bestiary ", Game.flags.get("best", {}).size())
	# resistances + talents
	Game.equip["ring"] = "ring:3:salamander+drache"
	print("res fire ", Game.resist("fire"), " res frost ", Game.resist("frost"))
	Game.flags["tp_earned"] = 12
	for id in ["k_klinge", "k_klinge", "k_klinge", "k_feuer", "w_auge", "m_macht"]:
		print("learn ", Talents.learn(id))
	print("free ", Talents.free_points(), " atk bonus ", Talents.bonus("atk"), " res fire now ", Game.resist("fire"))
	Game.skills["schwert"] = 55.0
	print("perk ", Talents.choose_perk("schwert", "a"), " / ", Talents.choose_perk("schwert", "b"), " open ", Talents.perk_open("schwert"))
	hud.open_menu("talents")
	await wait(0.6)
	await shot("v20_talents")
	hud.menu_tab = "gear"
	hud._build_menu()
	await wait(0.6)
	await shot("v20_gear")
	hud.close_menu()
	# migration of a v1 save
	var old := {"skills": {"schwert": 70.0}, "inv": {"gold": 500, "splitter": 3}, "flags": {"regions_open": 30, "rift_0": true, "rift_1": true, "boss_dead": true, "ach": {"x": 1}, "home_owned": true, "quest_arrow": false}, "equip": {}, "hp": 50}
	var mg := Game.migrate_world(old)
	print("migrated ", mg["flags"], " inv ", mg["inv"])
	# world map
	hud.open_menu("map")
	await wait(0.6)
	await shot("v20_map")
	hud.close_menu()
	get_tree().quit()
