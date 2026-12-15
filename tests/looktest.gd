extends "res://tests/progtest.gd"
## Character creation. `-- --test=looktest`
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
	await wait(0.8)
	print("menu tab ", hud.menu_tab, " open ", hud.menu != null)
	await shot("look_00_default")
	var sets := [
		{"sex": "m", "hair": 0, "hair_col": 1, "eye": 1, "skin": 4, "scar": 1, "beard": 4, "ear": 0},
		{"sex": "f", "hair": 1, "hair_col": 3, "eye": 2, "skin": 0, "scar": 0, "beard": 0, "ear": 2},
		{"sex": "f", "hair": 3, "hair_col": 2, "eye": 5, "skin": 2, "scar": 2, "beard": 0, "ear": 3},
		{"sex": "m", "hair": 6, "hair_col": 4, "eye": 3, "skin": 5, "scar": 3, "beard": 0, "ear": 0},
		{"sex": "m", "hair": 5, "hair_col": 7, "eye": 4, "skin": 1, "scar": 4, "beard": 3, "ear": 0},
		{"sex": "f", "hair": 4, "hair_col": 6, "eye": 1, "skin": 3, "scar": 0, "beard": 0, "ear": 1},
		{"sex": "m", "hair": 2, "hair_col": 5, "eye": 0, "skin": 0, "scar": 0, "beard": 2, "ear": 0},
	]
	for i in sets.size():
		Looks.save_look(sets[i])
		hud._build_menu()
		await wait(0.5)
		await shot("look_%02d" % (i + 1))
	hud.close_menu()
	Game.flags["look_done"] = true
	await wait(0.5)
	await shot("look_world")
	get_tree().quit()
