extends "res://tests/progtest.gd"
## NPC idle walking. `-- --test=npcwalk`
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
	var npcs := []
	for n in main.entities.get_children():
		if n is Npc:
			npcs.append(n)
	var start := npcs.map(func(n): return n.position)
	main.player.position += Vector2(0, 400)
	await wait(20.0)
	var moved := 0
	var maxd := 0.0
	for i in npcs.size():
		var d: float = npcs[i].position.distance_to(npcs[i].home)
		maxd = maxf(maxd, d)
		if npcs[i].position.distance_to(start[i]) > 3.0 or npcs[i].moving:
			moved += 1
	print("npcs ", npcs.size(), " moved ", moved, " max from home ", maxd)
	get_tree().quit()
