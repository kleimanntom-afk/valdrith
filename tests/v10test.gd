extends "res://tests/progtest.gd"
## v1.0 checks: `-- --test=v10test`

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run10()

func kill_all() -> void:
	for e in main.get_enemies():
		if is_instance_valid(e) and e.has_method("take_hit"):
			e.take_hit(999999.0, Vector2.ZERO)
	await wait(0.3)

func run10() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	Game.hp = 99999
	Game.flags["rift_0"] = true
	main.view.refresh_progress()
	var tp: Vector2i = main.tower_portal_tile()
	print("portal at ", tp, " open ", main.tower_open())
	tp(tp.x, tp.y + 2, Vector2.UP)
	await wait(0.8)
	await shot("y01_portal_world")
	main.do_interact()
	await wait(0.8)
	await skip_dialog()
	print("map ", main.map_name, " level ", main.map_level, " enemies ", main.count_enemies())
	await shot("y02_floor1")
	for f in 6:
		Game.hp = Game.max_hp()
		var fl: int = main.tower_floor()
		if RiftTower.is_boss_floor(fl):
			await wait(0.5)
			print("boss floor ", fl, " boss ", main.boss.display_name if main.boss else "none")
			var bp: Vector2 = main.boss.position
			tp(int(bp.x / 16), int(bp.y / 16) + 3, Vector2.UP)
			await wait(1.0)
			await shot("y03_riftlord")
			main.tower_descend()
			print("descend blocked, still ", main.map_name)
			main.boss.take_hit(9999999.0, Vector2.ZERO)
			await wait(0.5)
		await kill_all()
		main.tower_descend()
		await wait(0.6)
		await skip_dialog()
		print("now ", main.map_name, " lvl ", main.map_level)
	await shot("y04_floor_deep")
	# leave by the stairs
	await skip_dialog()
	var up: Vector2i = main._find_tile("U")
	main.player.position = Vector2(up.x * 16 + 8, up.y * 16 - 24)
	await wait(0.5)
	main.player.position = Vector2(up.x * 16 + 8, up.y * 16 + 8)
	await wait(0.8)
	print("left to ", main.map_name, " best ", Game.flags.get("tower_best"), " board ", main.board())
	# NG+
	Game.flags[Story.final_flag()] = true
	print("can ng ", main.can_start_ng())
	main.start_ng()
	await wait(0.8)
	await skip_dialog()
	print("ng ", Game.ng(), " regions_open ", Game.flags.get("regions_open", 1), " region lvl0 ", main.region_level(0), " rift_0 ", Game.flags.get("rift_0", false), " goal ", main.current_goal())
	var seen := {}
	for i in 400:
		var it := Items.roll_loot(main.region_level(0) + 10, true)
		var d := Items.def(it)
		for k in ["leech", "cdr", "luck"]:
			if d.has(k):
				seen[k] = true
		if int(d.get("tier", 0)) >= 10:
			seen["tier" + str(d["tier"])] = it
	print("ng loot ", seen.keys())
	for k in seen:
		if str(k).begins_with("tier"):
			print(Items.item_name(seen[k]), ": ", Items.describe(seen[k]))
			break
	Game.inv["gold"] = 1000
	hud.open_menu("chronik")
	await wait(0.4)
	await shot("y05_chronik")
	hud.close_menu()
	await shot("y06_ng_world")
	print("AUTOTEST DONE")
	get_tree().quit()
