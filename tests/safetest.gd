extends "res://tests/progtest.gd"
## Safe zone + gate guards. `-- --test=safetest`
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
	var guards := []
	for n in main.npcs:
		if n.npc_id == "wache":
			guards.append(n)
	print("guards ", guards.size(), " spots ", SafeZone.gate_spots(main).size())
	var town: Dictionary = main.wdata["towns"][0]
	var inside := Vector2((int(town["x"]) + 9.5) * 16.0, (int(town["y"]) + 9.5) * 16.0)
	print("hero safe ", SafeZone.safe_at(main, main.player.position), " center safe ", SafeZone.safe_at(main, inside))
	# damage inside is ignored
	main.player.position = inside
	var hp0: float = Game.hp
	main.player.take_damage(50.0, Vector2.RIGHT)
	print("hp inside ", hp0, " -> ", Game.hp)
	# a monster next to the fence (far from gates) cannot walk in
	var fence := Vector2((int(town["x"]) + 2.5) * 16.0, (int(town["y"]) - 1.5) * 16.0)
	var e: Node = main.spawn_enemy("wolf", fence, 1)
	main.player.position = inside
	await wait(4.0)
	print("wolf entered ", SafeZone.safe_at(main, e.position) if is_instance_valid(e) else "dead")
	# a monster at a gate gets struck by the guards
	if not guards.is_empty():
		var g: Node = guards[0]
		var e2: Node = main.spawn_enemy("wolf", g.position + Vector2(30, 0), 1)
		await wait(4.0)
		print("gate wolf alive ", is_instance_valid(e2) and e2.hp > 0.0)
		main.player.position = g.position + Vector2(0, 30)
		await wait(1.0)
		await shot("guards")
	get_tree().quit()
