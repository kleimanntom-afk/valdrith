extends "res://tests/progtest.gd"
## Talent tree view. `-- --test=treetest`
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
	Game.flags["tp_earned"] = 16
	for id in ["k_klinge", "k_klinge", "k_klinge", "k_haut", "k_wucht", "m_macht", "m_quell", "m_quell", "w_auge"]:
		Talents.learn(id)
	hud.talent_sel = "k_feuer"
	hud.open_menu("talents")
	await wait(0.6)
	await shot("tree")
	# tap a node in the tree
	var tv: TalentTreeView = hud.menu.find_children("*", "TalentTreeView", true, false)[0]
	print("tree size ", tv.size, " nodes ", tv._nodes.size())
	get_tree().quit()
