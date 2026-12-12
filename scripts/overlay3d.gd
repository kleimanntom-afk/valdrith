class_name Overlay3D
extends Node2D
## Screen-space overlay for the 3D view: floating combat text, sparks, health bars, NPC hints.

var main: Node
var view: View3D
var font: Font


func _ready() -> void:
	font = Ui.body_font()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main.hud.title or view == null or view.world == null or main.player == null or not is_instance_valid(main.player):
		return
	var fx: Fx = main.fx
	for pt in fx.parts:
		var a: float = 1.0 - pt["t"] / pt["life"]
		var c: Color = pt["c"]
		c.a = a
		var sp := view.to_screen(pt["p"], 0.5 + pt["t"] * 0.6)
		draw_rect(Rect2(sp - Vector2(1, 1), Vector2(2, 2)), c)
	for pz in main.puzzles:
		if pz["open"] or not pz["ordered"]:
			continue
		var sws: Array = pz["switches"]
		for i in sws.size():
			var c: Vector2i = sws[i]
			var sp4 := view.to_screen(Vector2((c.x + 0.5) * 16.0, (c.y + 0.5) * 16.0), 1.1)
			var lbl: String = ["I", "II", "III", "IV"][i]
			var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			draw_string_outline(font, sp4 + Vector2(-tw / 2, 0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color(0, 0, 0, 0.8))
			draw_string(font, sp4 + Vector2(-tw / 2, 0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e0c0ff"))
	for bo in fx.bolts:
		var pa := view.to_screen(bo["a"], 0.6)
		var pb := view.to_screen(bo["b"], 0.6)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(bo["seed"]) + int(bo["t"] * 30.0)
		var pts := PackedVector2Array([pa])
		var nseg := 6
		var nrm := (pb - pa).orthogonal().normalized()
		for i in range(1, nseg):
			pts.append(pa.lerp(pb, float(i) / nseg) + nrm * rng.randf_range(-5.0, 5.0))
		pts.append(pb)
		var c: Color = bo["c"]
		c.a = 1.0 - bo["t"] / 0.4
		draw_polyline(pts, Color(c.r, c.g, c.b, c.a * 0.35), 4.0)
		draw_polyline(pts, Color(1, 1, 1, c.a), 1.2)
	for e in main.entities.get_children():
		if not (e is Entity) or e.is_queued_for_deletion():
			continue
		if e is Enemy and e.hp < e.max_hp:
			var sp2 := view.to_screen(e.position, 1.25 * e.draw_scale)
			draw_rect(Rect2(sp2.x - 9, sp2.y, 18, 3), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(sp2.x - 8.5, sp2.y + 0.5, 17.0 * e.hp / e.max_hp, 2), Color("e04040") if not e.elite else Color("ff9030"))
		if e is Enemy and e.elite:
			var sp3 := view.to_screen(e.position, 1.25 * e.draw_scale)
			var nm: String = e.display_name
			var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
			draw_string_outline(font, sp3 + Vector2(-w / 2, -3), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, Color(0, 0, 0, 0.8))
			draw_string(font, sp3 + Vector2(-w / 2, -3), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("ffb060"))
		if e is Npc and e.near(main.player.position):
			var sp4 := view.to_screen(e.position, 1.75)
			var y := sp4.y + sin(Time.get_ticks_msec() * 0.006) * 1.5
			draw_rect(Rect2(sp4.x - 3, y - 7, 6, 8), Color("1a1424"))
			draw_rect(Rect2(sp4.x - 2, y - 6, 4, 6), Color("ffe060"))
			draw_rect(Rect2(sp4.x - 0.5, y - 5, 1, 2.5), Color("1a1424"))
			draw_rect(Rect2(sp4.x - 0.5, y - 1.8, 1, 1), Color("1a1424"))
		if e is Npc and main.player.position.distance_to(e.position) < 90.0:
			var sp5 := view.to_screen(e.position, 1.6)
			var nm2: String = e.display_name
			var w2 := font.get_string_size(nm2, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
			draw_string_outline(font, sp5 + Vector2(-w2 / 2, -10), nm2, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, Color(0, 0, 0, 0.7))
			draw_string(font, sp5 + Vector2(-w2 / 2, -10), nm2, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("d8e8ff"))
	for tx in fx.texts:
		var c2: Color = tx["c"]
		c2.a = clampf(1.5 - tx["t"] * 1.6, 0.0, 1.0)
		var s: String = tx["s"]
		var sp6 := view.to_screen(tx["p"], 1.0)
		var w3 := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var p: Vector2 = sp6 - Vector2(w3 / 2.0, 0)
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color(0, 0, 0, c2.a))
		draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, c2)
