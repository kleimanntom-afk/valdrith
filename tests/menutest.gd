extends "res://tests/progtest.gd"
## Sub-tabs of Aufträge and Optionen. `-- --test=menutest`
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
	for pair in [["options", "koop"], ["quest", "auftraege"]]:
		hud.sub_tab[pair[0]] = pair[1]
		hud.open_menu(pair[0])
		await wait(0.4)
		await shot("menu_%s_%s" % pair)
	get_tree().quit()
