extends "res://tests/progtest.gd"
## House furniture. `-- --test=decotest`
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
	await wait(0.5)
	await skip_dialog()
	Game.inv["gold"] = 50000
	var carp := false
	for n in main.npcs:
		if n.npc_id == "zimmermann":
			carp = true
			main.player.position = n.position + Vector2(0, 14)
	print("carpenter ", carp)
	await wait(1.0)
	await shot("carpenter")
	hud.open_menu("zimmermann")
	await wait(0.3)
	await shot("carp_menu")
	hud.close_menu()
	for k in ["tisch", "stuhl", "stuhl", "regal", "laterne", "bett", "banner_rot", "kerzen"]:
		print(Deco.buy(k))
	for i in 6:
		Deco.buy("teppich_rot")
	Game.add_item("moebel_waffenwand", 1, false)
	Game.add_item("moebel_teppich_gold", 2, false)
	Game.flags["home_owned"] = true
	main.load_map(Home.NAME, "stairs")
	await wait(0.5)
	var places := [[Vector2i(10, 4), "tisch", 0], [Vector2i(9, 4), "stuhl", 1], [Vector2i(11, 4), "stuhl", 3], [Vector2i(16, 2), "regal", 0],
		[Vector2i(18, 5), "laterne", 0], [Vector2i(17, 3), "bett", 0], [Vector2i(13, 2), "banner_rot", 0], [Vector2i(14, 5), "kerzen", 0], [Vector2i(5, 2), "waffenwand", 0]]
	for p in places:
		print(Deco.place(main, p[0], p[1], p[2], randi() % 6))
	for y in [7, 8]:
		for x in [9, 10, 11]:
			print(Deco.place(main, Vector2i(x, y), "teppich_rot", 0))
	print(Deco.place(main, Vector2i(14, 8), "teppich_gold", 0), Deco.place(main, Vector2i(15, 8), "teppich_gold", 0))
	Game.flags["home_floor"] = "dunkel"
	Game.flags["home_wall"] = 3
	main.view.on_map_loaded()
	main.player.position = Vector2(12 * 16.0, 6 * 16.0)
	await wait(1.0)
	await shot("house_deco")
	hud.deco_tile = Vector2i(10, 4)
	hud.open_menu("deko")
	await wait(0.3)
	await shot("deco_menu")
	hud.close_menu()
	print("solid table ", main.world.get_c(10, 4), " store ", Deco.store(main, Vector2i(10, 4)), " -> ", main.world.get_c(10, 4))
	get_tree().quit()
