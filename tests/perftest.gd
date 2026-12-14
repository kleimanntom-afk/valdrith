extends "res://tests/progtest.gd"
## v2.0 performance: frame cost per graphics quality. `-- --test=perftest`
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	var t := Time.get_ticks_msec()
	main.load_map("world", "start")
	print("load_map ms ", Time.get_ticks_msec() - t)
	go()


func measure(tag: String) -> void:
	await wait(1.5)
	var n := 0
	var proc := 0.0
	var dc := 0.0
	var obj := 0.0
	var prim := 0.0
	var t0 := Time.get_ticks_usec()
	while n < 60:
		await get_tree().process_frame
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		obj += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		prim += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		n += 1
	var frame := (Time.get_ticks_usec() - t0) / 60000.0
	print("%s q=%d frame %.1f ms proc %.2f ms draws %d objs %d prims %dk nodes %d lights %d" % [tag, Game.gfx, frame, proc / n * 1000.0, dc / n, obj / n, prim / n / 1000.0,
		get_tree().get_node_count(), get_tree().get_nodes_in_group("gfx_light").size()])


func census() -> void:
	var v = main.view
	var out := {}
	for root in v.get_children():
		var cnt := 0
		for m in root.find_children("*", "GeometryInstance3D", true, false):
			if (m as GeometryInstance3D).is_visible_in_tree():
				cnt += 1
		if cnt > 0:
			out[root.name + ":" + root.get_class()] = cnt
	print("census ", out)
	var all := 0
	var byp := {}
	for m in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if (m as GeometryInstance3D).is_visible_in_tree():
			all += 1
			var p: Node = m
			while p.get_parent() != v and p.get_parent() != get_tree().root:
				p = p.get_parent()
			var k := str(p.get_parent().name) + "/" + p.get_class()
			byp[k] = byp.get(k, 0) + 1
	print("all geom ", all, " ", byp)
	var ci := 0
	for c in get_tree().root.find_children("*", "CanvasItem", true, false):
		if (c as CanvasItem).is_visible_in_tree():
			ci += 1
	print("canvas items visible ", ci)


func ft() -> float:
	var t0 := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t0) / 120000.0


func blame() -> void:
	OS.low_processor_usage_mode = false
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await wait(1.0)
	var base: float = await ft()
	print("blame base %.2f" % base)
	var tc := Time.get_ticks_usec()
	for k in 5:
		var nd: Node = main.view._build_chunk(Vector2i(20 + k, 20))
		nd.free()
	print("chunk build %.2f ms" % ((Time.get_ticks_usec() - tc) / 5000.0))
	var groups := {"view": [main.view], "hud": [main.hud], "overlay": [main.overlay], "main": [main], "world": [main.world], "fx": [main.fx]}
	var npcs := []
	var ens := []
	var other := []
	for n in main.entities.get_children():
		if n is Npc:
			npcs.append(n)
		elif n is Enemy:
			ens.append(n)
		elif n != main.player:
			other.append(n)
	groups["npcs"] = npcs
	groups["enemies"] = ens
	groups["other_ent"] = other
	groups["player"] = [main.player]
	for g in groups:
		var t0 := Time.get_ticks_usec()
		for k in 30:
			for n in groups[g]:
				if n.has_method("_process"):
					n._process(1.0 / 60.0)
		print("blame %s (%d) %.3f ms/frame" % [g, groups[g].size(), (Time.get_ticks_usec() - t0) / 30000.0])


func go() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	main.day_time = 0.8
	for q in [2, 1, 0]:
		Game.set_gfx(q)
		await measure("town")
		await shot("perf_town_q%d" % q)
		if q == 0:
			census()
	var c: Array = main.regions[3]["center"]
	tp(int(c[0]), int(c[1]))
	for q in [2, 0]:
		Game.set_gfx(q)
		await measure("field")
	Game.set_gfx(0)
	await blame()
	var t := Time.get_ticks_msec()
	Game.flags["regions_open"] = 5
	main.update_locks()
	print("update_locks ms ", Time.get_ticks_msec() - t)
	get_tree().quit()
