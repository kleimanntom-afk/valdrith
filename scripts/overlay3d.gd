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
	_quest_arrow()
	var sg: String = main.shrine_near()
	if sg != "" or not main.trial.is_empty():
		var g2: String = sg if sg != "" else str(main.trial["g"])
		var gd: Dictionary = Shrines.GODS[g2]
		var stt: Vector2i = main.shrine_tile(g2)
		var sp5 := view.to_screen(Vector2((stt.x + 0.5) * 16.0, (stt.y + 0.5) * 16.0), 2.8)
		var txt := "Schrein von %s" % gd["name"]
		if not main.trial.is_empty():
			txt = "Prüfung von %s" % gd["name"]
			if main.trial.has("limit"):
				txt += " · %d s" % maxi(0, ceili(float(main.trial["limit"]) - float(main.trial["t"])))
			if str(gd["trial"]) == "waves":
				txt += " · Welle %d/3" % int(main.trial["wave"])
			if str(gd["trial"]) == "race":
				txt += " · %d Steine" % main.trial["stones"].size()
		elif Shrines.blessed(g2):
			txt += " · " + ("aktiv" if Shrines.is_on(g2) else "Aktion: Segen wählen")
		else:
			txt += " · Aktion: Prüfung"
		var tw5 := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string_outline(font, sp5 + Vector2(-tw5 / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color(0, 0, 0, 0.85))
		draw_string(font, sp5 + Vector2(-tw5 / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, gd["col"])
	for mk in fx.marks:
		var k: float = mk["t"] / mk["life"]
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(view.to_screen(mk["p"] + Vector2.from_angle(a) * mk["r"], 0.05))
		var mc: Color = mk["c"]
		if (pts[0] - pts[12]).length() > 2.0:
			draw_colored_polygon(pts, Color(mc.r, mc.g, mc.b, 0.12 + 0.2 * k))
		pts.append(pts[0])
		draw_polyline(pts, Color(mc.r, mc.g, mc.b, 0.9), 1.5)
		var inner := PackedVector2Array()
		for i in 25:
			var a2 := TAU * i / 24.0
			inner.append(view.to_screen(mk["p"] + Vector2.from_angle(a2) * mk["r"] * k, 0.05))
		draw_polyline(inner, Color(1, 1, 1, 0.6), 1.0)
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
		if e is Companion:
			var spc := view.to_screen(e.position, 1.25 * e.draw_scale)
			var nmc: String = e.pet_name
			var wc := font.get_string_size(nmc, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
			draw_string_outline(font, spc + Vector2(-wc / 2, -3), nmc, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, Color(0, 0, 0, 0.8))
			draw_string(font, spc + Vector2(-wc / 2, -3), nmc, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("a0ffa0"))
			draw_rect(Rect2(spc.x - 9, spc.y, 18, 3), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(spc.x - 8.5, spc.y + 0.5, 17.0 * clampf(e.hp / e.max_hp, 0.0, 1.0), 2), Color("60e070"))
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
		if e is RemotePlayer:
			var spr := view.to_screen(e.position, 1.9)
			var nmr: String = e.pname
			var wr := font.get_string_size(nmr, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
			draw_string_outline(font, spr + Vector2(-wr / 2, -8), nmr, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 2, Color(0, 0, 0, 0.8))
			draw_string(font, spr + Vector2(-wr / 2, -8), nmr, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("80e0ff"))
			draw_rect(Rect2(spr.x - 11, spr.y - 5, 22, 3), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(spr.x - 10.5, spr.y - 4.5, 21.0 * clampf(e.hp_ratio, 0.0, 1.0), 2), Color("60e070"))
		if e is Npc and e.region_k >= 0:
			var spw := view.to_screen(e.position, 1.75)
			var stw := int(Game.flags.get("wq_%d" % e.region_k, 0))
			if stw < 2 and not e.near(main.player.position) and main.player.position.distance_to(e.position) < 260.0:
				var mk := "!" if stw == 0 else "?"
				var bobw := sin(Time.get_ticks_msec() * 0.005) * 1.5
				draw_string_outline(font, spw + Vector2(-2.5, -4 + bobw), mk, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, 0.8))
				draw_string(font, spw + Vector2(-2.5, -4 + bobw), mk, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ffd040") if stw == 0 else Color("c0c0c0"))
			if e.following:
				draw_rect(Rect2(spw.x - 11, spw.y + 2, 22, 3), Color(0, 0, 0, 0.65))
				draw_rect(Rect2(spw.x - 10.5, spw.y + 2.5, 21.0 * e.hp / e.max_hp, 2), Color("60e070"))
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


## Quest arrow: a small pointer around the hero toward the current goal.
func _quest_arrow() -> void:
	if not Game.flags.get("quest_arrow", true) or main.hud.menu != null:
		return
	var gt: Vector2i = main.goal_tile()
	if gt.x < 0:
		return
	var pp: Vector2 = main.player.position
	var tp := Vector2((gt.x + 0.5) * 16.0, (gt.y + 0.5) * 16.0)
	var d := tp - pp
	var tiles := d.length() / 16.0
	if tiles < 4.0:
		return
	var ps := view.to_screen(pp, 0.6)
	var ahead := view.to_screen(pp + d.normalized() * 48.0, 0.6)
	var dir := (ahead - ps).normalized()
	if dir == Vector2.ZERO:
		return
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 220.0)
	var c := Color(0.85, 0.7, 1.0, 0.9 * pulse)
	var tip := ps + dir * 34.0
	var side := dir.orthogonal() * 7.0
	var pts := PackedVector2Array([tip, tip - dir * 14.0 + side, tip - dir * 9.0, tip - dir * 14.0 - side])
	var outline := PackedVector2Array([tip + dir * 2.0, tip - dir * 16.0 + side * 1.3, tip - dir * 10.0, tip - dir * 16.0 - side * 1.3])
	draw_colored_polygon(outline, Color(0, 0, 0, 0.55 * pulse))
	draw_colored_polygon(pts, c)
	var txt := "%d m" % roundi(tiles)
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	var lp := ps + dir * 48.0 + Vector2(-tw / 2.0, 3.0)
	draw_string_outline(font, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 3, Color(0, 0, 0, 0.7))
	draw_string(font, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.9, 0.82, 1.0, 0.9))
