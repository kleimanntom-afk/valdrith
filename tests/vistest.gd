extends "res://tests/v13test.gd"
## v1.5.5: tavern visuals, inventory preview + stats, individual NPC looks. `-- --test=vistest`
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	go2()


func go2() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	# NPCs in Hollerbrunn
	var t: Dictionary = main.wdata["towns"][0]
	tp(int(t["x"]) + 9, int(t["y"]) + 10)
	await wait(1.0)
	await shot("v_npcs_holler")
	t = main.wdata["towns"][1]
	tp(int(t["stone"][0]), int(t["stone"][1]) + 2)
	await wait(1.0)
	await shot("v_npcs_town1")
	# a line-up of residents with different looks
	tp(int(t["stone"][0]) - 12, int(t["stone"][1]) + 8)
	await wait(0.3)
	var names := ["Ada", "Bruno", "Cilli", "Dietmar", "Erna", "Falk", "Gesa", "Hannes", "Ida", "Jost"]
	for i in names.size():
		var npc := Npc.new()
		npc.main = main
		npc.setup_resident(names[i], 1000 + i * 37)
		npc.position = main.player.position + Vector2((i % 5 - 2) * 22, -26 if i < 5 else 18)
		npc.home = npc.position
		main.entities.add_child(npc)
		main.npcs.append(npc)
	for i in 4:
		var sm := Npc.new()
		sm.main = main
		sm.setup(["smith", "merchant", "mage", "hermit"][i])
		sm.position = main.player.position + Vector2(-60 + i * 40, 50)
		sm.home = sm.position
		main.entities.add_child(sm)
		main.npcs.append(sm)
	await wait(1.0)
	await shot("v_npcs_lineup")
	# inventory with set items
	Game.equip["helm"] = "set:bollwerk:helm:10"
	Game.equip["ruestung"] = "set:bollwerk:ruestung:10"
	Game.equip["waffe"] = "langschwert:3:wolf+fuchs"
	hud.open_menu("gear")
	await wait(0.8)
	await shot("v_inventory")
	hud.close_menu()
	# tavern
	var tav_house := ""
	for y in range(380, 620):
		for x in range(380, 620):
			if main.world.get_c(x, y) == "D" and main.house_info("haus-%d-%d" % [x, y])["kind"] == "tavern":
				tav_house = "haus-%d-%d" % [x, y]
				break
		if tav_house != "":
			break
	if tav_house == "":
		for y in range(150, 320):
			for x in range(150, 320):
				if main.world.get_c(x, y) == "D" and main.house_info("haus-%d-%d" % [x, y])["kind"] == "tavern":
					tav_house = "haus-%d-%d" % [x, y]
					break
			if tav_house != "":
				break
	print("tavern ", tav_house)
	main.load_map(tav_house, "stairs")
	await wait(0.6)
	await skip_dialog()
	tp(3, 3, Vector2.UP)
	await wait(0.3)
	main.do_interact()
	await wait(0.4)
	Game.inv["gold"] = 1000
	hud.tav["stake"] = 50
	hud.tav["opp"] = "Alter Fenn"
	hud.tav["game"] = "dice"
	hud.tav["pd"] = [6, 6, 3, 6, 2]
	hud.tav["nd"] = [1, 2, 4, 5, 6]
	hud.tav["hold"] = [true, true, false, true, false]
	hud.tav["phase"] = "reroll"
	hud._dice_start()
	hud._build_menu()
	await wait(0.2)
	await shot("v_dice_rolling")
	await wait(1.0)
	await shot("v_dice_hold")
	hud._dice_reroll(true)
	hud._build_menu()
	await wait(1.2)
	await shot("v_dice_done")
	print("dice ", hud.tav["pd"], " vs ", hud.tav["nd"], " ", hud.tav.get("msg", ""))
	# cards
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var dk := Tavern.deck(rng)
	hud.tav["game"] = "cards"
	hud.tav["ph"] = dk.slice(0, 5)
	hud.tav["nh"] = dk.slice(5, 10)
	hud.tav["round"] = 0
	hud.tav["score"] = [0, 0]
	hud.tav["table"] = []
	hud.tav["tricks"] = []
	hud.tav["phase"] = "cards"
	hud.tav["log"] = []
	hud.tav.erase("msg")
	hud._npc_lead()
	hud._build_menu()
	await wait(0.6)
	await shot("v_cards_lead")
	hud._play_card(0)
	hud._build_menu()
	await wait(0.6)
	await shot("v_cards_trick1")
	hud._play_card(0)
	hud._build_menu()
	await wait(0.6)
	await shot("v_cards_trick2")
	hud._play_card(0)
	hud._build_menu()
	await wait(0.8)
	await shot("v_cards_end")
	print("cards ", hud.tav["score"], " ", hud.tav.get("msg", ""))
	get_tree().quit()
