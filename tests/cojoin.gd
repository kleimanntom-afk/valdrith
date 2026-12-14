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
	await wait(1.5)
	Net.my_name = "Freund"
	if "--rtc" in OS.get_cmdline_user_args():
		await wait(2.0)
		Net.join_online(FileAccess.get_file_as_string("/tmp/room.txt"))
	else:
		Net.join_game("127.0.0.1")
	var g := 0
	while Net.peers.is_empty() and g < 250:
		g += 1
		await wait(0.1)
	await wait(2.0)
	await skip_dialog()
	print("CLIENT status: ", Net.status, " map ", main.map_name, " pos ", main.world.tile_at(main.player.position), " regions ", main.regions_open())
	print("CLIENT remotes: ", Net.remotes.size(), " mirrors ", Net.mirrors.size())
	await shot("co_client_view")
	# attack mirrors
	var kills := 0
	var gold0: int = Game.inv["gold"]
	for t in 200:
		Game.hp = Game.max_hp()
		if hud.dialog_active():
			await skip_dialog()
		var best: Node = null
		for nid in Net.mirrors:
			var m: Node = Net.mirrors[nid]
			if is_instance_valid(m):
				best = m
				break
		if best == null:
			break
		main.player.position = best.position + Vector2(0, 12)
		main.player.facing = Vector2.UP
		main.player.attack_cd = 0
		main.do_attack()
		await wait(0.05)
	print("CLIENT mirrors after fight: ", Net.mirrors.size(), " pickups ", main.entities.get_children().filter(func(x): return x is Pickup).size())
	await wait(2.0)
	await shot("co_client_after")
	g = 0
	while main.map_name == "world" and g < 60:
		g += 1
		await wait(0.1)
	print("CLIENT followed to: ", main.map_name)
	await wait(0.5)
	await shot("co_client_house")
	g = 0
	while main.map_name != "world" and g < 60:
		g += 1
		await wait(0.1)
	print("CLIENT back: ", main.map_name)
	g = 0
	while not main.map_name.begins_with("riss-") and g < 80:
		g += 1
		await wait(0.1)
	await wait(0.5)
	print("CLIENT tower: ", main.map_name, " enemies(mirrors) ", Net.mirrors.size())
	await shot("co_client_tower")
	g = 0
	while main.map_name != "world" and g < 80:
		g += 1
		await wait(0.1)
	await wait(1.5)
	print("CLIENT board ", main.board())
	Game.inv["gold"] = 500
	main.pvp_invite(1, "cards", 50)
	var g3 := 0
	while g3 < 200:
		g3 += 1
		if not main.pvp.is_empty() and main.pvp["state"] == "play":
			for i in 5:
				main.pvp_play_card(i)
		if not main.pvp.is_empty() and main.pvp["state"] == "done":
			break
		await wait(0.1)
	print("CLIENT pvp ", main.pvp.get("state", "-"), " result ", main.pvp.get("result", "-"), " mine ", main.pvp.get("mine", {}), " gold ", Game.inv["gold"])
	await wait(1.0)
	print("CLIENT DONE")
	get_tree().quit()
