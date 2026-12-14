extends "res://tests/progtest.gd"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	go()

func go() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.3)
	await skip_dialog()
	Net.my_name = "Tom"
	if "--rtc" in OS.get_cmdline_user_args():
		Net.host_online()
		var w := 0
		while not Net.status.contains("Raum-Code") and w < 100:
			w += 1
			await wait(0.1)
		var f := FileAccess.open("/tmp/room.txt", FileAccess.WRITE)
		f.store_string(Net.room_code)
		f.close()
		hud.open_menu("options")
		await wait(0.3)
		await shot("rtc_host_options")
		hud.close_menu()
	else:
		Net.host_game()
	print("HOST status: ", Net.status)
	var g := 0
	while Net.peers.is_empty() and g < 200:
		g += 1
		await wait(0.1)
	print("HOST peers: ", Net.peers.keys(), " names ", Net.player_names())
	await wait(1.0)
	# spawn enemies near players
	Game.hp = 9999
	for i in 4:
		main.spawn_enemy("slime", main.player.position + Vector2(40 + i * 10, -30), 1, "")
	await wait(1.0)
	print("HOST remotes: ", Net.remotes.size(), " enemies ", main.count_enemies())
	hud.open_menu("options")
	await wait(0.3)
	await shot("co_host_options")
	hud.close_menu()
	for t in 60:
		Game.hp = Game.max_hp()
		await wait(0.1)
	await shot("co_host_view")
	print("HOST enemies after: ", main.count_enemies())
	# go into a house, client should follow
	main.load_map("haus-492-485", "stairs")
	await wait(2.0)
	print("HOST in house, peer map: ", Net.peers.values()[0]["map"] if not Net.peers.is_empty() else "-")
	await shot("co_host_house")
	main.load_map("world", "return")
	await wait(3.0)
	# endless rift together
	Game.flags["rift_0"] = true
	main.enter_tower()
	await wait(2.5)
	await skip_dialog()
	print("HOST tower ", main.map_name, " peer map ", Net.peers.values()[0]["map"] if not Net.peers.is_empty() else "-")
	main.tower_end(true)
	main.load_map("world", "return")
	await wait(3.0)
	print("HOST board ", main.board())
	# tavern duel: the client challenges us to Runenkarten
	Game.inv["gold"] = 500
	var g2 := 0
	while g2 < 200:
		g2 += 1
		if not main.pvp_invite_in.is_empty():
			main.pvp_answer(true)
		if not main.pvp.is_empty() and main.pvp["state"] == "play" and main.pvp["g"] == "cards":
			for i in 5:
				main.pvp_play_card(i)
		if not main.pvp.is_empty() and main.pvp["state"] == "done":
			break
		await wait(0.1)
	print("HOST pvp ", main.pvp.get("state", "-"), " result ", main.pvp.get("result", "-"), " gold ", Game.inv["gold"])
	var g5 := 0
	while g5 < 150 and main.duel_in < 0:
		g5 += 1
		await wait(0.1)
	print("HOST duel invite from ", main.duel_in)
	main.duel_answer(true)
	g5 = 0
	while g5 < 150 and not main.duel.is_empty():
		g5 += 1
		await wait(0.1)
	print("HOST duel over, hp ", roundi(Game.hp), "/", roundi(Game.max_hp()))
	var gold0 := int(Game.inv["gold"])
	var erz0 := int(Game.inv.get("erz", 0))
	g5 = 0
	while g5 < 150 and main.trade_in.is_empty():
		g5 += 1
		await wait(0.1)
	print("HOST trade in ", main.trade_in)
	main.trade_answer(true)
	await wait(2.0)
	print("HOST trade erz +", int(Game.inv.get("erz", 0)) - erz0, " gold ", int(Game.inv["gold"]) - gold0, " trades ", Chronik.cnt("trades"))
	g5 = 0
	while g5 < 100 and main.save_in.is_empty():
		g5 += 1
		await wait(0.1)
	print("HOST save from client: ", Game.save_summary(main.save_in.get("data", {})) if not main.save_in.is_empty() else "none")
	await wait(1.5)
	print("HOST DONE")
	get_tree().quit()
