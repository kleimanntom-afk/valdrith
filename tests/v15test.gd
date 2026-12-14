extends "res://tests/progtest.gd"
## v1.5 checks: save transfer code, quest arrow, controller. `-- --test=v15test`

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
	run15()

func pad(b: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.15)
	var e2 := InputEventJoypadButton.new()
	e2.button_index = b
	e2.pressed = false
	Input.parse_input_event(e2)
	await wait(0.15)

func run15() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	god = true
	await transfer()
	await arrow()
	await controller()
	print("V15 DONE")
	get_tree().quit()

func transfer() -> void:
	Game.inv["gold"] = 4321
	Game.skills["magie"] = 77.5
	Game.flags["regions_open"] = 6
	Game.flags["boss_dead"] = true
	var code := Game.export_code()
	print("code len ", code.length(), " head ", code.substr(0, 24))
	print("bad code -> ", Game.decode_code("hallo").is_empty(), " ", Game.decode_code(code.substr(0, code.length() - 40)).is_empty())
	var d := Game.decode_code("  " + code.substr(0, 100) + "\n" + code.substr(100) + " \n")
	print("decoded ok ", not d.is_empty(), " summary ", Game.save_summary(d))
	Game.new_game()
	print("after new game gold ", Game.inv["gold"], " magie ", Game.skills["magie"])
	main.apply_transfer(d)
	await wait(1.0)
	print("after import gold ", Game.inv["gold"], " magie ", Game.skills["magie"], " regions ", main.regions_open(), " map ", main.map_name, " bak ", FileAccess.file_exists(Game.SAVE_PATH + ".bak"))
	DisplayServer.clipboard_set(code)
	hud.open_menu("options")
	await wait(0.3)
	hud.pending_import = Game.decode_code(DisplayServer.clipboard_get())
	hud._build_menu()
	await wait(0.3)
	await shot("t01_transfer_confirm")
	hud.pending_import = {}
	hud.close_menu()

func arrow() -> void:
	Game.flags["regions_open"] = 6
	Game.flags["boss_dead"] = true
	print("goal ", main.current_goal(), " tile ", main.goal_tile())
	Game.flags["regions_open"] = 5
	Game.flags.erase("boss_dead")
	print("goal ", main.current_goal(), " tile ", main.goal_tile())
	await wait(1.0)
	await shot("q01_arrow")
	Game.flags["regions_open"] = 6
	Game.flags["boss_dead"] = true
	await wait(0.5)
	await shot("q02_arrow")

func controller() -> void:
	await pad(JOY_BUTTON_START)
	print("pad ", Game.pad, " menu open ", hud.menu != null, " tab ", hud.menu_tab)
	await wait(0.2)
	var fo := get_viewport().gui_get_focus_owner()
	print("focus ", fo.get_class() if fo else "none")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	print("after RB tab ", hud.menu_tab)
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	print("after RB tab ", hud.menu_tab)
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	print("after LB tab ", hud.menu_tab)
	await wait(0.2)
	await shot("c01_pad_menu")
	var fo2 := get_viewport().gui_get_focus_owner()
	print("focus2 ", (fo2.text if fo2 is Button else fo2.get_class()) if fo2 else "none")
	await pad(JOY_BUTTON_B)
	print("menu closed ", hud.menu == null)
	var cd0: float = main.player.attack_cd
	await pad(JOY_BUTTON_A)
	print("attack cd ", cd0, " -> ", main.player.attack_cd)
	await pad(JOY_BUTTON_BACK)
	print("back -> spell swap, menu open ", hud.menu != null)
	if hud.menu:
		hud.close_menu()
	# dodge roll via LT
	await wait(1.0)
	var p0: Vector2 = main.player.position
	god = false
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_TRIGGER_LEFT
	m.axis_value = 1.0
	Input.parse_input_event(m)
	await wait(0.05)
	print("dodge t ", main.player.dodge_t, " invuln ", main.player.invuln)
	var hp0: float = Game.hp
	main.player.take_damage(10.0, Vector2.RIGHT)
	print("hit during roll: hp ", hp0, " -> ", Game.hp)
	await shot("d01_dodge")
	var m2 := InputEventJoypadMotion.new()
	m2.axis = JOY_AXIS_TRIGGER_LEFT
	m2.axis_value = 0.0
	Input.parse_input_event(m2)
	await wait(0.4)
	print("dodge moved ", snappedf(p0.distance_to(main.player.position), 0.1), " px, cd ", snappedf(main.player.dodge_cd, 0.01), " dodges ", Chronik.cnt("dodges"))
	main.player.dodge()
	print("dodge during cd ignored: ", main.player.dodge_t <= 0.0)
	god = true
	await rebinding()

func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.1)
	var e2 := InputEventKey.new()
	e2.physical_keycode = k
	e2.keycode = k
	e2.pressed = false
	Input.parse_input_event(e2)
	await wait(0.1)

func rebinding() -> void:
	await wait(1.0)
	hud.open_menu("options")
	await wait(0.2)
	hud.menu_tab = "keys"
	hud._build_menu()
	await wait(0.2)
	hud.rebind = "attack"
	hud.rebind_i = 0
	await key(KEY_X)
	print("attack keys ", Game.keys_of("attack").map(func(k): return Game.key_name(k)), " msg ", hud.menu_msg)
	hud.rebind = "dodge"
	hud.rebind_i = 0
	await key(KEY_X)
	print("X moved to dodge: attack ", Game.keys_of("attack").map(func(k): return Game.key_name(k)), " dodge ", Game.keys_of("dodge").map(func(k): return Game.key_name(k)))
	hud.pad_rebind = "dodge"
	await pad(JOY_BUTTON_Y)
	print("pad dodge ", Game.pad_name(Game.pad_keys["dodge"]), " cast ", Game.pad_name(Game.pad_keys["cast"]))
	await shot("k01_keys")
	hud.close_menu()
	await wait(0.3)
	await pad(JOY_BUTTON_Y)
	print("Y -> dodge cd ", snappedf(main.player.dodge_cd, 0.01))
	await wait(1.0)
	await key(KEY_X)
	print("X -> dodge cd ", snappedf(main.player.dodge_cd, 0.01))
	var txt := FileAccess.get_file_as_string(Game.SETTINGS_PATH)
	print("settings saved keys ", txt.contains("\"keys\""), " pad ", txt.contains("\"pad\""))
	Game.default_keys()
	Game.save_settings()
	print("reset attack ", Game.keys_of("attack").map(func(k): return Game.key_name(k)), " pad cast ", Game.pad_name(Game.pad_keys["cast"]))
