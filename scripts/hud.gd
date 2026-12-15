class_name Hud
extends Control
## Touch controls, HUD, dialogs, title screen and the character/crafting menu.

var main: Node
var font: Font
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var held := {}  # touch index -> button id
var buttons: Array = []
var toasts: Array = []
var banner_text := ""
var banner_t := 0.0
var dialog_name := ""
var dialog_lines: Array = []
var dialog_i := 0
var title := false
var t := 0.0
var menu: Control
var menu_at_stone := false
var menu_at_bench := false
var menu_station := ""
var menu_msg := ""
var confirm_new := false


func _ready() -> void:
	font = Ui.body_font()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font_size = 9
	theme = th
	Game.toast.connect(add_toast)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var s := get_viewport_rect().size
	var W := s.x
	var H := s.y
	buttons = [
		{"id": "attack", "label": "Schwert", "pos": Vector2(W - 44, H - 44), "r": 25.0, "col": Color("b83030")},
		{"id": "shoot", "label": "Bogen", "pos": Vector2(W - 100, H - 30), "r": 18.0, "col": Color("3a7a3a")},
		{"id": "cast", "label": "Magie", "pos": Vector2(W - 34, H - 102), "r": 18.0, "col": Color("6a3a9a")},
		{"id": "interact", "label": "Aktion", "pos": Vector2(W - 90, H - 84), "r": 17.0, "col": Color("a8802a")},
		{"id": "potion", "label": "Trank", "pos": Vector2(W - 92, 46), "r": 12.0, "col": Color("a03048")},
		{"id": "menu", "label": "Menü", "pos": Vector2(W - 92, 17), "r": 12.0, "col": Color("4a4a5a")},
		{"id": "mount", "label": "Reiten", "pos": Vector2(W - 92, 75), "r": 11.0, "col": Color("5a6a8a")},
		{"id": "swap_arrow", "label": "Pfeil", "pos": Vector2(W - 132, H - 22), "r": 10.0, "col": Color("3a6a3a")},
		{"id": "special", "label": "Spezial", "pos": Vector2(W - 148, H - 64), "r": 15.0, "col": Color("b08020")},
		{"id": "swap_special", "label": "", "pos": Vector2(W - 168, H - 90), "r": 9.0, "col": Color("806020")},
		{"id": "dodge", "label": "Rolle", "pos": Vector2(W - 196, H - 36), "r": 14.0, "col": Color("4a7a9a")},
		{"id": "swap_spell", "label": "Zauber", "pos": Vector2(W - 64, H - 124), "r": 10.0, "col": Color("5a3a8a")},
	]


# ------------------------------------------------------------------ public
func show_title() -> void:
	title = true
	get_tree().paused = true


func banner(s: String) -> void:
	banner_text = s
	banner_t = 2.8


func add_toast(s: String, col: Color) -> void:
	toasts.append({"s": s, "c": col, "t": 0.0})
	if toasts.size() > 5:
		toasts.pop_front()


func show_dialog(n: String, lines: Array) -> void:
	dialog_name = n
	dialog_lines = lines
	dialog_i = 0
	_release_all()
	get_tree().paused = true


func dialog_active() -> bool:
	return dialog_i < dialog_lines.size()


func _advance_dialog() -> void:
	dialog_i += 1
	Game.play_sfx("select", 0.0)
	if not dialog_active():
		dialog_lines = []
		if menu == null:
			get_tree().paused = false


func _release_all() -> void:
	joy_index = -1
	joy_vec = Vector2.ZERO
	held.clear()


# ------------------------------------------------------------------ input
var _trig := {}


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if not Game.pad:
			Game.pad = true
			if menu:
				_build_menu()
		if event.pressed:
			if pad_rebind != "" and _pad_rebind(event.button_index):
				return
			_on_pad(event.button_index)
		return
	if event is InputEventJoypadMotion:
		var ax: int = event.axis
		var v: float = event.axis_value
		if absf(v) > 0.5 and not Game.pad:
			Game.pad = true
			if menu:
				_build_menu()
		if ax == JOY_AXIS_TRIGGER_LEFT or ax == JOY_AXIS_TRIGGER_RIGHT:
			var down := v > 0.6
			if down and not _trig.get(ax, false):
				if pad_rebind == "" or not _pad_rebind(Game.PAD_TRIG + ax):
					_on_pad(Game.PAD_TRIG + ax)
			_trig[ax] = v > 0.3 if _trig.get(ax, false) else down
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if Game.pad and event.pressed:
			Game.pad = false
	if event is InputEventKey and event.pressed and not event.echo:
		if rebind != "":
			var kc: int = event.physical_keycode
			if kc != KEY_ESCAPE:
				Game.bind_key(rebind, rebind_i, kc)
				menu_msg = "%s liegt jetzt auf %s." % [Game.KEY_ACTIONS[rebind][0], Game.key_name(kc)]
			else:
				menu_msg = ""
			rebind = ""
			get_viewport().set_input_as_handled()
			_build_menu()
			return
		if typing():
			return
		_on_key(event.physical_keycode)
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if title:
				title = false
				get_tree().paused = false
				_look_pending = _want_look()
				Game.play_sfx("select", 0.0)
				return
			if dialog_active():
				_advance_dialog()
				return
			if menu != null:
				return
			for b in buttons:
				if not _btn_on(b):
					continue
				if pos.distance_to(b["pos"]) < b["r"] + 7.0:
					held[event.index] = b["id"]
					_press(b["id"])
					return
			if pos.x < get_viewport_rect().size.x * 0.5 and joy_index == -1:
				joy_index = event.index
				joy_origin = pos
				joy_vec = Vector2.ZERO
		else:
			held.erase(event.index)
			if event.index == joy_index:
				joy_index = -1
				joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == joy_index:
			var d: Vector2 = event.position - joy_origin
			if d.length() > 30.0:
				joy_origin += d - d.limit_length(30.0)
				d = d.limit_length(30.0)
			joy_vec = d / 30.0
			if joy_vec.length() < 0.2:
				joy_vec = Vector2.ZERO


var rebind := ""
var rebind_i := 0


## true while a text field has focus (names, room codes): keys then belong to the text.
func typing() -> bool:
	var fo := get_viewport().gui_get_focus_owner()
	return fo is LineEdit or fo is TextEdit


func _on_key(k: int) -> void:
	if title:
		title = false
		get_tree().paused = false
		_look_pending = _want_look()
		return
	var act := Game.action_for_key(k)
	if dialog_active():
		if k == KEY_ENTER or act in ["attack", "interact"]:
			_advance_dialog()
		return
	if menu != null:
		if k == KEY_ESCAPE or act == "menu":
			close_menu()
		return
	if k == KEY_ESCAPE:
		_press("menu")
		return
	if act in ["up", "down", "left", "right", ""]:
		return
	_press(act)


## Game controller (Xbox layout): A Schwert, X Bogen, Y Zauber, B Aktion, LB Heiltrank, RB Spezial,
## LT Ausweichen, RT Pfeilart, L3 Reiten, R3 Spezial wechseln, Start Menü, Back Zauber wechseln.
func _on_pad(b: int) -> void:
	if title:
		title = false
		get_tree().paused = false
		_look_pending = _want_look()
		Game.play_sfx("select", 0.0)
		get_viewport().set_input_as_handled()
		return
	if dialog_active():
		if b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X]:
			_advance_dialog()
		get_viewport().set_input_as_handled()
		return
	if menu != null:
		match b:
			JOY_BUTTON_LEFT_SHOULDER, 100 + JOY_AXIS_TRIGGER_LEFT:
				_menu_tab_step(-1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_RIGHT_SHOULDER, 100 + JOY_AXIS_TRIGGER_RIGHT:
				_menu_tab_step(1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_B, JOY_BUTTON_START:
				close_menu()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_BACK:
				close_menu()
				get_viewport().set_input_as_handled()
		return
	if b == JOY_BUTTON_START:
		_press("menu")
	elif not b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		var act := Game.pad_action(b)
		if act != "":
			_press(act)
	get_viewport().set_input_as_handled()


var pad_rebind := ""


## Next controller button after choosing an action in the options goes onto that action.
func _pad_rebind(b: int) -> bool:
	if b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		return false
	var act := pad_rebind
	pad_rebind = ""
	if b == JOY_BUTTON_START:
		menu_msg = ""
	else:
		Game.bind_pad(act, b)
		menu_msg = "%s liegt jetzt auf %s." % [Game.KEY_ACTIONS[act][0], Game.pad_name(b)]
	get_viewport().set_input_as_handled()
	_build_menu()
	return true


func _press(id: String) -> void:
	match id:
		"attack":
			main.do_attack()
		"shoot":
			main.do_shoot()
		"cast":
			main.do_cast()
		"interact":
			main.do_interact()
		"potion":
			main.do_potion()
		"mount":
			main.toggle_mount()
		"dodge":
			if main.player:
				main.player.dodge()
		"menu":
			open_menu("char")
		"special":
			main.do_special()
		"swap_special":
			var spc := Game.cycle_special()
			Game.play_sfx("select", 0.0)
			add_toast("Spezialattacke: %s" % (Game.SPECIALS[spc]["name"] if spc != "" else "keine"), Color("ffe0a0"))
		"swap_arrow":
			var a := Game.cycle_arrow()
			Game.play_sfx("select", 0.0)
			add_toast("Munition: %s (%d)" % [Game.ARROWS[a][0], int(Game.inv.get(a, 0))], Color("c0f0a0"))
		"swap_spell":
			if not Game.flags.get("feuerball", false):
				add_toast("Du kennst noch keinen Zauber.", Color("c0a0ff"))
				return
			var sp := Game.cycle_spell()
			Game.play_sfx("select", 0.0)
			add_toast("Zauber: %s" % Game.SPELLS[sp]["name"], Color("d0b0ff"))


# ------------------------------------------------------------------ loop
var _look_pending := false


func _want_look() -> bool:
	if Game.flags.get("look_done", false):
		return false
	for a in OS.get_cmdline_user_args():
		if (a.begins_with("--test") and a != "--test=looktest") or a == "--autotest":
			return false
	return true


func _process(delta: float) -> void:
	if _look_pending and not title and not dialog_active() and menu == null:
		_look_pending = false
		open_menu("look")
	t += delta
	banner_t = maxf(0.0, banner_t - delta)
	for tt in toasts:
		tt["t"] += delta
	toasts = toasts.filter(func(x): return x["t"] < 3.2)
	if not get_tree().paused and "attack" in held.values():
		main.do_attack()
	queue_redraw()


func _draw() -> void:
	var s := get_viewport_rect().size
	if title:
		_draw_title(s)
		return
	_draw_bars()
	_draw_controls(s)
	# toasts
	var y := 76.0
	for tt in toasts:
		var a := clampf(3.2 - tt["t"], 0.0, 1.0)
		var c: Color = tt["c"]
		c.a = a
		_text_f(tt["s"], Vector2(s.x / 2.0, y), 9, c, true)
		y += 11.0
	if banner_t > 0.0:
		var a2 := clampf(banner_t, 0.0, 1.0)
		var tf2 := Ui.title_font()
		var bw2 := tf2.get_string_size(banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string_outline(tf2, Vector2((s.x - bw2) / 2.0, s.y * 0.3), banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, a2 * 0.7))
		draw_string(tf2, Vector2((s.x - bw2) / 2.0, s.y * 0.3), banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.9, 0.68, a2))
		draw_line(Vector2(s.x / 2.0 - bw2 / 2.0, s.y * 0.3 + 5), Vector2(s.x / 2.0 + bw2 / 2.0, s.y * 0.3 + 5), Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, a2 * 0.6), 1.0)
	var bb: Node = null
	if main and main.boss != null and is_instance_valid(main.boss) and main.boss.active:
		bb = main.boss
	elif main and main.wboss != null and is_instance_valid(main.wboss) and main.wboss.active and main.player and main.wboss.position.distance_to(main.player.position) < 400.0:
		bb = main.wboss
	if bb != null:
		var b = bb
		var bw := 200.0
		var bx := (s.x - bw) / 2.0
		_bar(Rect2(bx, 30, bw, 6), maxf(0.0, b.hp / b.max_hp), Color("a03ad0"))
		var tf3 := Ui.title_font()
		var nw := tf3.get_string_size(b.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string_outline(tf3, Vector2((s.x - nw) / 2.0, 26), b.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0, 0, 0, 0.8))
		draw_string(tf3, Vector2((s.x - nw) / 2.0, 26), b.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8d0ff"))
	if dialog_active():
		_draw_dialog(s)


func _bar(r: Rect2, frac: float, col: Color, ghost := -1.0) -> void:
	draw_style_box(Ui.box(Color(0, 0, 0, 0.7), Color(1, 1, 1, 0.12), 1, 2, 0), r.grow(1.0))
	frac = clampf(frac, 0.0, 1.0)
	if ghost > frac:
		draw_rect(Rect2(r.position, Vector2(r.size.x * ghost, r.size.y)), Color(1, 0.9, 0.7, 0.35))
	var f := Rect2(r.position, Vector2(r.size.x * frac, r.size.y))
	if f.size.x > 0.5:
		draw_rect(f, col.darkened(0.15))
		draw_rect(Rect2(f.position, Vector2(f.size.x, r.size.y * 0.45)), col.lightened(0.18))
		draw_rect(Rect2(f.end.x - 1.0, f.position.y, 1.0, r.size.y), Color(1, 1, 1, 0.5))


var _hp_ghost := 1.0
var _mini_tex: ImageTexture
var _mini_t := 0.0
var _mini_img_map := ""
var _mini_src: Image


func _draw_bars() -> void:
	var mh := Game.max_hp()
	var mm := Game.max_mana()
	var frame := Rect2(4, 4, 150, 40)
	draw_style_box(Ui.box(Color(0.03, 0.035, 0.05, 0.72), Color(Ui.GOLD_DIM.r, Ui.GOLD_DIM.g, Ui.GOLD_DIM.b, 0.6), 1, 4, 0), frame)
	# emblem
	draw_circle(Vector2(20, 20), 12.5, Color(0.02, 0.02, 0.03, 0.9))
	draw_arc(Vector2(20, 20), 12.5, 0, TAU, 32, Ui.GOLD, 1.2, true)
	Ui.draw_icon(self, "helm", Rect2(9, 9, 22, 22), Color(0.82, 0.82, 0.88))
	var hf := Game.hp / mh
	_hp_ghost = maxf(hf, _hp_ghost - get_process_delta_time() * 0.35)
	_bar(Rect2(37, 9, 92, 8), hf, Color("c83434"), _hp_ghost)
	_text_f("%d / %d" % [ceili(Game.hp), ceili(mh)], Vector2(83, 16), 7, Color.WHITE, true)
	_bar(Rect2(37, 21, 92, 5), Game.mana / mm, Color("3a6ee0"))
	var am := Game.current_arrow()
	var line := "◆ %d   ➶ %d   ✚ %d" % [Game.inv["gold"], int(Game.inv.get(am, 0)), Game.inv["trank"]]
	_text_f(line, Vector2(37, 37), 8, Color("e8dcc0"))
	if main and main.map_name != "" and not main.regions.is_empty():
		_text_f("◈ " + main.current_goal(), Vector2(6, 54), 7, Color("d8b8ff"))
	if main and main.map_name == Farm.NAME:
		_text_f(("☾ " if main.day_time > 0.66 and main.day_time < 0.92 else "☀ ") + Farm.status_line(), Vector2(6, 64), 6, Color("c8e0a8"))
	if main and main.map_name == "world":
		var wl: String = ("☾ Nacht" if main.is_night() else "☀ Tag") + " · " + str(main.WEATHER_NAMES.get(main.weather, ""))
		_text_f(wl, Vector2(6, 64), 6, Color("a8b8d8"))
		if main.wboss_info != "":
			_text_f("☠ " + main.wboss_info, Vector2(6, 73), 7, Color("ff9a7a"))
		if not main.egame.is_empty():
			_text_f("❄ %s: %d/%d · %d s" % [Events.SEASONS[Events.season()]["game"], int(main.egame["n"]), int(main.egame["goal"]), ceili(float(main.egame["t"]))], Vector2(6, 82), 7, Color("c0e8ff"))
	var extra := []
	if Game.inv["schluessel"] > 0:
		extra.append("Schlüssel %d" % Game.inv["schluessel"])
	if Game.flags.get("moorstiefel", false):
		extra.append("Moorstiefel")
	for bk in Game.buffs:
		extra.append("%s %ds" % [{"kraft": "Stärke", "schutz": "Schutz", "fackel": "Fackel"}.get(bk, Game.MEAL_NAMES.get(bk, bk)), ceili(Game.buffs[bk])])
	if not extra.is_empty():
		_text_f("   ".join(extra), Vector2(8, 73 if main and main.map_name == "world" else 64), 7, Ui.GOLD)
	_draw_minimap()


func _draw_minimap() -> void:
	if main == null or main.player == null or not is_instance_valid(main.player):
		return
	var s := get_viewport_rect().size
	var sz := 64.0
	var r := Rect2(s.x - sz - 6, 6, sz, sz)
	_mini_t -= get_process_delta_time()
	var span := 44 if main.map_name == "world" else 30
	var pt: Vector2i = main.world.tile_at(main.player.position)
	if _mini_t <= 0.0 or _mini_img_map != main.map_name:
		_mini_t = 0.25
		if _mini_img_map != main.map_name or _mini_src == null:
			_mini_img_map = main.map_name
			if main.map_name == "world":
				main.map_texture()
				_mini_src = main._map_img
			else:
				var w: int = main.world.w
				var h: int = main.world.h
				_mini_src = Image.create(w, h, false, Image.FORMAT_RGB8)
				for y in h:
					for x in w:
						var c: String = main.world.get_c(x, y)
						if main.map_theme == "sea":
							_mini_src.set_pixel(x, y, Color(0.12, 0.25, 0.45) if c == "~" else (Color(0.75, 0.68, 0.45) if c == "s" else (Color(0.4, 0.3, 0.2) if c == "b" else Color(0.3, 0.45, 0.22))))
						else:
							_mini_src.set_pixel(x, y, Color(0.08, 0.07, 0.1) if c in ["#", "t"] else Color(0.42, 0.4, 0.38))
		var img := Image.create(span, span, false, Image.FORMAT_RGB8)
		img.fill(Color(0.03, 0.03, 0.05))
		img.blit_rect(_mini_src, Rect2i(pt.x - span / 2, pt.y - span / 2, span, span), Vector2i.ZERO)
		if main.map_name == "world":
			for key in main.wdata["entrances"]:
				var parts := str(key).split(",")
				var ep := Vector2i(int(parts[0]), int(parts[1])) - pt + Vector2i(span / 2, span / 2)
				if ep.x >= 1 and ep.y >= 1 and ep.x < span - 1 and ep.y < span - 1:
					img.fill_rect(Rect2i(ep.x - 1, ep.y - 1, 3, 3), Color("ff8a30"))
			for rk in main.regions_open():
				if Game.flags.get("rift_%d" % rk, false):
					continue
				var rp: Array = main.regions[rk]["rift"]
				var rpp := Vector2i(int(rp[0]), int(rp[1])) - pt + Vector2i(span / 2, span / 2)
				if rpp.x >= 1 and rpp.y >= 1 and rpp.x < span - 1 and rpp.y < span - 1:
					img.fill_rect(Rect2i(rpp.x - 1, rpp.y - 1, 3, 3), Color("d060ff"))
		if _mini_tex == null or _mini_tex.get_width() != span:
			_mini_tex = ImageTexture.create_from_image(img)
		else:
			_mini_tex.update(img)
	draw_style_box(Ui.box(Color(0, 0, 0, 0.7), Ui.GOLD_DIM, 1, 4, 0), r.grow(2))
	draw_texture_rect(_mini_tex, r, false, Color(0.85, 0.85, 0.85))
	var k := sz / span
	for e in main.entities.get_children():
		if not (e is Entity) or e == main.player:
			continue
		var d: Vector2 = (e.position / 16.0 - Vector2(pt) - Vector2(0.5, 0.5)) * k + r.get_center() + Vector2(k / 2, k / 2)
		if not r.grow(-1).has_point(d):
			continue
		if e is Npc:
			draw_circle(d, 1.6, Color("ffe060"))
		elif e is Companion:
			draw_circle(d, 1.4, Color("60ff80"))
		elif e is Enemy or e is Boss or e is Witch:
			draw_circle(d, 1.3 if not (e is Boss or e is Witch) else 2.4, Color("ff4040"))
	var c := r.get_center()
	var f: Vector2 = main.player.facing.normalized()
	draw_colored_polygon(PackedVector2Array([c + f * 4.0, c + f.orthogonal() * 2.5 - f * 2.0, c - f.orthogonal() * 2.5 - f * 2.0]), Color.WHITE)
	var nm: String = main._region_name() if main.map_name == "world" else main.map_title(main.map_name)
	_text_c(nm, Vector2(r.get_center().x, r.end.y + 10), 7, Color("e8dcc0"))


func _text_f(str_: String, p: Vector2, size: int, c: Color, center := false) -> void:
	var f := Ui.body_font()
	if center:
		p.x -= f.get_string_size(str_, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	draw_string_outline(f, p, str_, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2, Color(0, 0, 0, c.a * 0.85))
	draw_string(f, p, str_, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _heart(c: Vector2, col: Color) -> void:
	draw_circle(c + Vector2(-1.6, -1), 2.2, col)
	draw_circle(c + Vector2(1.6, -1), 2.2, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3.7, -0.5), c + Vector2(3.7, -0.5), c + Vector2(0, 3.8)]), col)


func _draw_controls(s: Vector2) -> void:
	# joystick
	var o := joy_origin if joy_index != -1 else Vector2(58, s.y - 56)
	var alpha := 0.35 if joy_index != -1 else 0.16
	draw_circle(o, 31.0, Color(0, 0, 0, alpha * 0.4))
	draw_arc(o, 30.0, 0, TAU, 40, Color(1, 1, 1, alpha), 1.5, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		draw_colored_polygon(PackedVector2Array([o + d * 26.0, o + d * 21.0 + d.orthogonal() * 3.0, o + d * 21.0 - d.orthogonal() * 3.0]), Color(1, 1, 1, alpha))
	draw_circle(o + joy_vec * 30.0, 12.0, Color(1, 1, 1, alpha + 0.2))
	draw_arc(o + joy_vec * 30.0, 12.0, 0, TAU, 32, Color(1, 1, 1, alpha + 0.3), 1.0, true)
	for b in buttons:
		if not _btn_on(b):
			continue
		var pressed: bool = b["id"] in held.values()
		var c: Color = b["col"]
		var r: float = b["r"] * (0.92 if pressed else 1.0)
		var p: Vector2 = b["pos"]
		draw_circle(p + Vector2(0, 1.5), r + 1.0, Color(0, 0, 0, 0.35))
		draw_circle(p, r, Color(0.04, 0.04, 0.06, 0.78))
		draw_circle(p, r * 0.86, Color(c.r, c.g, c.b, 0.55 if pressed else 0.32))
		draw_circle(p + Vector2(0, -r * 0.3), r * 0.55, Color(1, 1, 1, 0.05))
		draw_arc(p, r, 0, TAU, 48, Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, 0.95 if pressed else 0.7), 1.3, true)
		draw_arc(p, r * 0.86, 0, TAU, 48, Color(0, 0, 0, 0.5), 0.8, true)
		_icon(b["id"], p + Vector2(0, -2 if r > 15.0 else 0), r * 0.5)
		if r > 15.0:
			_text_f(b["label"], p + Vector2(0, r * 0.74), 6, Color(1, 1, 1, 0.85), true)
	if Game.flags.get("feuerball", false):
		var mb = buttons[2]
		var sp := Game.current_spell()
		_text_c("%d" % ceili(Game.spell_cost_of(sp)), mb["pos"] + Vector2(mb["r"] * 0.75, -mb["r"] * 0.6), 6, Color("b0c8ff"))
		_text_f(Game.SPELLS[sp]["name"], mb["pos"] + Vector2(0, -mb["r"] - 4), 6, Color("d8c0ff"), true)
	var spb: Dictionary = buttons.filter(func(bb): return bb["id"] == "special")[0]
	var spc := Game.current_special()
	if spc != "" and main.player:
		_text_f(Game.SPECIALS[spc]["name"], spb["pos"] + Vector2(0, -spb["r"] - 3), 6, Color("ffe0a0"), true)
		var cdv: float = main.player.special_cd.get(spc, 0.0)
		if cdv > 0.0:
			var frac: float = cdv / float(Game.SPECIALS[spc]["cd"])
			draw_arc(spb["pos"], spb["r"] - 2.0, -PI / 2, -PI / 2 + TAU * frac, 24, Color(0, 0, 0, 0.6), 4.0)
	var sbn = buttons[1]
	var am := Game.current_arrow()
	if am != "pfeile":
		_text_f(Game.ARROWS[am][0], sbn["pos"] + Vector2(0, -sbn["r"] - 3), 6, Color("c8f0a8"), true)


func _btn_on(b: Dictionary) -> bool:
	if b["id"] == "mount":
		return int(Game.inv.get("zuegel", 0)) > 0
	return true


func _icon(id: String, p: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.95)
	match id:
		"mount":
			draw_arc(p + Vector2(0, s * 0.1), s * 0.8, PI * 0.95, TAU + PI * 0.05, 16, w, s * 0.35, true)
			if main.player and main.player.mounted:
				draw_circle(p + Vector2(0, s * 0.3), s * 0.3, Color("a0ffa0"))
		"special":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.3, -s * 0.3), p + Vector2(s, 0), p + Vector2(s * 0.3, s * 0.3),
				p + Vector2(0, s), p + Vector2(-s * 0.3, s * 0.3), p + Vector2(-s, 0), p + Vector2(-s * 0.3, -s * 0.3)]), Color("ffe080"))
		"dodge":
			draw_arc(p + Vector2(0, s * 0.15), s * 0.7, PI * 1.1, TAU + PI * 0.15, 16, w, 1.6, true)
			var tip2 := p + Vector2(s * 0.62, s * 0.5)
			draw_colored_polygon(PackedVector2Array([tip2 + Vector2(-3, -1), tip2 + Vector2(2.5, -2.5), tip2 + Vector2(1, 3)]), w)
			if main.player and main.player.dodge_cd > 0.0:
				draw_arc(p, s * 1.25, -PI / 2, -PI / 2 + TAU * (1.0 - main.player.dodge_cd / 0.85), 20, Color(1, 1, 1, 0.5), 1.5, true)
		"swap_arrow", "swap_spell", "swap_special":
			draw_arc(p, s * 0.8, 0.3, TAU - 0.6, 20, w, 1.4, true)
			var tip := p + Vector2.from_angle(0.3) * s * 0.8
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-2.5, -1.5), tip + Vector2(2.5, -1.5), tip + Vector2(0, 2.5)]), w)
		"attack":
			var a := p + Vector2(-s, s)
			var bb := p + Vector2(s, -s)
			draw_line(a, bb, w, 2.5, true)
			draw_line(p + Vector2(-s * 0.85, s * 0.15), p + Vector2(-s * 0.15, s * 0.85), Color("ffd860"), 2.5, true)
		"shoot":
			draw_arc(p + Vector2(-s * 0.4, 0), s, -PI / 2.6, PI / 2.6, 16, w, 2.0, true)
			draw_line(p + Vector2(-s * 0.4 + s * 0.48, -s * 0.88), p + Vector2(-s * 0.4 + s * 0.48, s * 0.88), Color(1, 1, 1, 0.6), 1.0, true)
			draw_line(p + Vector2(-s * 0.6, 0), p + Vector2(s * 1.1, 0), Color("ffd860"), 1.5, true)
		"cast":
			var pts := PackedVector2Array()
			for i in 10:
				var rr := s if i % 2 == 0 else s * 0.45
				pts.append(p + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * rr)
			draw_colored_polygon(pts, Color("ffb060"))
		"interact":
			draw_circle(p, s * 0.9, Color(1, 1, 1, 0.0))
			draw_rect(Rect2(p + Vector2(-s * 0.18, -s), Vector2(s * 0.36, s * 1.2)), w)
			draw_rect(Rect2(p + Vector2(-s * 0.18, s * 0.5), Vector2(s * 0.36, s * 0.36)), w)
		"potion":
			draw_circle(p + Vector2(0, s * 0.25), s * 0.7, Color("ff6070"))
			draw_rect(Rect2(p + Vector2(-s * 0.2, -s * 0.9), Vector2(s * 0.4, s * 0.6)), w)
		"menu":
			for i in 3:
				draw_rect(Rect2(p + Vector2(-s * 0.7, -s * 0.6 + i * s * 0.55), Vector2(s * 1.4, s * 0.25)), w)


func _draw_dialog(s: Vector2) -> void:
	var r := Rect2(40, s.y - 78, s.x - 80, 70)
	draw_rect(Rect2(0, s.y - 96, s.x, 96), Color(0, 0, 0, 0.35))
	draw_style_box(Ui.box(Color(0.035, 0.04, 0.055, 0.95), Ui.GOLD_DIM, 1, 4, 0), r)
	draw_line(r.position + Vector2(10, 18), Vector2(r.end.x - 10, r.position.y + 18), Color(Ui.GOLD_DIM.r, Ui.GOLD_DIM.g, Ui.GOLD_DIM.b, 0.4), 1.0)
	var y := r.position.y + 13
	if dialog_name != "":
		draw_string(Ui.title_font(), Vector2(r.position.x + 10, y), dialog_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Ui.GOLD)
	y += 17
	draw_multiline_string(Ui.body_font(), Vector2(r.position.x + 10, y), dialog_lines[dialog_i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 26, 10, 4, Ui.TEXT)
	if int(t * 3.0) % 2 == 0:
		var p := r.end - Vector2(12, 8)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, 0), p + Vector2(3, 4)]), Color("ffd860"))


func _draw_title(s: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.02, 0.04, 0.55))
	for i in 24:
		draw_rect(Rect2(0, s.y * 0.2 + i * 3, s.x, 3), Color(0, 0, 0, 0.25 * (1.0 - absf(i - 12) / 12.0)))
	var tf := Ui.title_font()
	var tw := tf.get_string_size("VALDRITH", HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	draw_string_outline(tf, Vector2((s.x - tw) / 2.0, s.y * 0.4), "VALDRITH", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 6, Color(0, 0, 0, 0.7))
	draw_string(tf, Vector2((s.x - tw) / 2.0, s.y * 0.4), "VALDRITH", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Ui.GOLD)
	var sw := tf.get_string_size("DIE SPLITTERKRONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(tf, Vector2((s.x - sw) / 2.0, s.y * 0.4 + 20), "DIE SPLITTERKRONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e8e0c8"))
	draw_line(Vector2(s.x / 2.0 - 90, s.y * 0.4 + 28), Vector2(s.x / 2.0 + 90, s.y * 0.4 + 28), Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, 0.5), 1.0)
	var a := 0.5 + 0.5 * sin(t * 3.0)
	_text_f("Tippe, um zu beginnen", Vector2(s.x / 2.0, s.y * 0.68), 11, Color(1, 1, 1, a), true)
	_text_f("Links: bewegen  ·  Rechts: Schwert, Bogen, Magie, Aktion  ·  PC: WASD, J K L E Q, Tab", Vector2(s.x / 2.0, s.y * 0.84), 8, Color(0.8, 0.8, 0.85), true)
	_text_f("Musik: Tanner Helland (CC BY 4.0)  ·  3D-Modelle: KayKit (CC0)", Vector2(s.x / 2.0, s.y * 0.84 + 12), 7, Color(0.6, 0.6, 0.65), true)


func _text(str_: String, p: Vector2, size: int, c: Color) -> void:
	draw_string_outline(font, p, str_, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, c.a * 0.8))
	draw_string(font, p, str_, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _text_c(str_: String, p: Vector2, size: int, c: Color) -> void:
	var w := font.get_string_size(str_, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(str_, p - Vector2(w / 2.0, 0), size, c)


# ------------------------------------------------------------------ menu
var menu_tab := "char"
var menu_shop := ""
var menu_shop_name := ""


func open_menu(tab := "char", shop := "", shop_name := "", station := "") -> void:
	menu_tab = tab
	menu_shop = shop
	menu_shop_name = shop_name
	menu_station = station
	menu_at_bench = station != ""
	menu_at_stone = tab == "travel"
	menu_msg = ""
	confirm_new = false
	_release_all()
	get_tree().paused = true
	Game.play_sfx("select", 0.0)
	_build_menu()


func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
	Game.save_game()
	if not dialog_active():
		get_tree().paused = false


var menu_sel := ""
var confirm_ng := false
var menu_sel_slot := ""


var _menu_body: Control = null
var _tab_ids: Array = []


func _focusables(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).visible:
			continue
		if c is BaseButton or c is Range:
			var ctl: Control = c
			if ctl.focus_mode != Control.FOCUS_NONE and not (c is BaseButton and (c as BaseButton).disabled):
				out.append(ctl)
		_focusables(c, out)


func _build_menu() -> void:
	var keep_focus := -1
	if menu and Game.pad and _menu_body and is_instance_valid(_menu_body):
		var old: Array = []
		_focusables(_menu_body, old)
		var fo := get_viewport().gui_get_focus_owner()
		keep_focus = old.find(fo)
	if menu:
		menu.queue_free()
	var s := get_viewport_rect().size
	var root_ctl := Control.new()
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)

	root_ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctl.theme = Ui.theme()
	add_child(root_ctl)
	menu = root_ctl
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.size = s
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(dim)
	var panel := PanelContainer.new()
	var sb := Ui.box(Ui.PANEL, Ui.GOLD_DIM, 1, 4, 7)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(10, 7)
	panel.size = Vector2(s.x - 20, s.y - 14)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctl.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	panel.add_child(root)
	# header: title + tabs + gold + close
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	root.add_child(tabs)
	var tal_note := " •" if Talents.free_points() > 0 or Talents.perks_pending() > 0 else ""
	var tab_list := [["char", "Charakter"], ["gear", "Inventar"], ["talents", "Talente" + tal_note], ["craft", "Herstellen"], ["quest", "Aufträge"], ["rep", "Ruf"], ["chronik", "Chronik"], ["map", "Karte"], ["options", "Optionen"]]
	if menu_shop != "":
		tab_list.append(["shop", "Handel"])
	if menu_at_stone:
		tab_list.append(["travel", "Reisen"])
	if menu_tab == "stash" or (main.map_name == Home.NAME and Home.owned()):
		tab_list.append(["stash", "Truhe"])
	if menu_tab == "event":
		tab_list.append(["event", "Fest"])
	if menu_tab == "arena":
		tab_list.append(["arena", "Arena"])
	if menu_tab == "hof":
		tab_list.append(["hof", "Hof"])
	if menu_tab == "deko":
		tab_list.append(["deko", "Einrichten"])
	if menu_tab == "zimmermann":
		tab_list.append(["zimmermann", "Zimmermann"])
	if menu_tab == "keys":
		tab_list.append(["keys", "Steuerung"])
	if menu_tab == "look":
		tab_list = [["look", "Aussehen"]]
	# workplace menus: only the workplace and the inventory, so the bar never overflows
	if menu_tab in ["hof", "deko", "zimmermann"]:
		tab_list = [[menu_tab, {"hof": "Hof", "deko": "Einrichten", "zimmermann": "Zimmermann"}[menu_tab]], ["gear", "Inventar"]]
	if menu_tab == "players" or (Net.active and not Net.peers.is_empty()):
		tab_list.append(["players", "Spieler"])
	if menu_tab == "tavern" or not main.pvp_invite_in.is_empty() or not main.pvp.is_empty():
		tab_list.append(["tavern", "Taverne"])
	_tab_ids = tab_list.map(func(t): return t[0])
	if tab_list.size() <= 7:
		var ttl := Ui.label("VALDRITH", 11, Ui.GOLD, true)
		ttl.custom_minimum_size = Vector2(62, 0)
		tabs.add_child(ttl)
	for tdef in tab_list:
		var tb := _button(tdef[1], func():
			menu_tab = tdef[0]
			menu_msg = ""
			_build_menu())
		if tab_list.size() > 7:
			tb.add_theme_font_size_override("font_size", 8)
		if menu_tab == tdef[0]:
			tb.add_theme_stylebox_override("normal", Ui.box(Color(0.26, 0.21, 0.13, 1.0), Ui.GOLD, 1, 3, 3))
			tb.add_theme_color_override("font_color", Ui.GOLD)
		tabs.add_child(tb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp)
	var coin := Ui.label("● %d" % Game.inv["gold"], 10, Color("ffd860"))
	coin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tabs.add_child(coin)
	tabs.add_child(_button("✕", close_menu))
	var line := ColorRect.new()
	line.color = Color(Ui.GOLD_DIM.r, Ui.GOLD_DIM.g, Ui.GOLD_DIM.b, 0.45)
	line.custom_minimum_size = Vector2(0, 1)
	root.add_child(line)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)
	match menu_tab:
		"char":
			_tab_char(body)
		"gear":
			_tab_gear(body)
		"talents":
			_tab_talents(body)
		"craft":
			_tab_craft(body)
		"shop":
			_tab_shop(body)
		"map":
			_tab_map(body)
		"quest":
			_tab_quest(body)
		"rep":
			_tab_rep(body)
		"chronik":
			_tab_chronik(body)
		"options":
			_tab_options(body)
		"travel":
			_tab_travel(body)
		"stash":
			_tab_stash(body)
		"tavern":
			_tab_tavern(body)
		"event":
			_tab_event(body)
		"arena":
			_tab_arena(body)
		"hof":
			_tab_farm(body)
		"deko":
			_tab_deco(body)
		"zimmermann":
			_tab_carpenter(body)
		"keys":
			_tab_keys(body)
		"look":
			_tab_look(body)
		"players":
			_tab_players(body)
	if menu_msg != "":
		var ml := Ui.label(menu_msg, 9, Color("b8f0a0"))
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		root.add_child(ml)
	_menu_body = body
	if Game.pad:
		_focus_body.call_deferred(keep_focus)


func _focus_body(idx: int) -> void:
	if menu == null or _menu_body == null or not is_instance_valid(_menu_body):
		return
	var list: Array = []
	_focusables(_menu_body, list)
	if list.is_empty():
		return
	var c: Control = list[clampi(idx, 0, list.size() - 1)]
	c.grab_focus()


## Shoulder buttons in the menu: previous / next tab.
func _menu_tab_step(d: int) -> void:
	if _tab_ids.is_empty():
		return
	var i := _tab_ids.find(menu_tab)
	menu_tab = str(_tab_ids[posmod(i + d, _tab_ids.size())])
	menu_msg = ""
	Game.play_sfx("select", 0.0)
	_build_menu()


func _card(parent: Control, title_text: String, min_w := 0.0, expand := true) -> VBoxContainer:
	var pc := PanelContainer.new()
	if expand:
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.custom_minimum_size = Vector2(min_w, 0)
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	pc.add_child(v)
	if title_text != "":
		v.add_child(Ui.label(title_text, 9, Ui.GOLD, true))
	return v


## Sub-tabs inside a menu tab: draws a row of buttons and returns [selected id, content box].
var sub_tab := {}


func _subtabs(body: Control, key: String, defs: Array) -> Array:
	var ids := defs.map(func(d): return d[0])
	var cur: String = sub_tab.get(key, defs[0][0])
	if not ids.has(cur):
		cur = defs[0][0]
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	body.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	v.add_child(row)
	for d in defs:
		var did: String = d[0]
		var b := _button(str(d[1]), func():
			sub_tab[key] = did
			menu_msg = ""
			_build_menu())
		b.add_theme_font_size_override("font_size", 8)
		if did == cur:
			b.add_theme_stylebox_override("normal", Ui.box(Color(0.2, 0.17, 0.11, 1.0), Ui.GOLD_DIM, 1, 3, 3))
			b.add_theme_color_override("font_color", Ui.GOLD)
		row.add_child(b)
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	v.add_child(content)
	return [cur, content]


func _column(parent: Control, title_text: String, scroll := true, min_w := 0.0) -> VBoxContainer:
	var outer := _card(parent, title_text, min_w)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scroll:
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.follow_focus = true
		sc.mouse_filter = Control.MOUSE_FILTER_PASS
		outer.add_child(sc)
		sc.add_child(col)
	else:
		outer.add_child(col)
	return col


func _skill_bar(v: float) -> Control:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(70, 5)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.max_value = 100.0
	bar.value = v
	var fill := StyleBoxFlat.new()
	fill.bg_color = Ui.GOLD
	fill.set_corner_radius_all(2)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.border_color = Color(1, 1, 1, 0.08)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	return bar


func _tab_char(body: Control) -> void:
	var left := _column(body, "Fähigkeiten")
	for k in Game.SKILL_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var l := Ui.label(Game.SKILL_NAMES[k], 9)
		l.custom_minimum_size = Vector2(80, 0)
		row.add_child(l)
		row.add_child(_skill_bar(Game.skills[k]))
		var vl := Ui.label("%.1f" % Game.skills[k], 9, Ui.GOLD)
		vl.custom_minimum_size = Vector2(26, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(vl)
		left.add_child(row)
	left.add_child(Ui.label("Meisterschaft (%d / %d aktiv)" % [Mastery.active().size(), Mastery.MAX_ACTIVE], 9, Ui.GOLD))
	var any_ready := false
	for k in Game.SKILL_ORDER:
		if not Mastery.LIST.has(k) or not Mastery.ready(k):
			continue
		any_ready = true
		var ks: String = k
		var on := Mastery.on(ks)
		var mb := _button(("★ " if on else "☆ ") + "%s – %s" % [Mastery.LIST[ks][0], Mastery.LIST[ks][1]], func():
			menu_msg = Mastery.toggle(ks)
			Game.play_sfx("select", 0.0)
			Chronik.check()
			_build_menu())
		mb.add_theme_font_size_override("font_size", 7)
		mb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if on:
			mb.add_theme_color_override("font_color", Ui.GOLD)
		left.add_child(mb)
	if not any_ready:
		var ml := Ui.label("Bringe eine Fähigkeit auf 100, um dich zu spezialisieren (z. B. Klingenmeister, Erzmagier). Zwei Meisterschaften können gleichzeitig aktiv sein.", 7, Ui.TEXT_DIM)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		ml.custom_minimum_size = Vector2(150, 0)
		left.add_child(ml)
	var right := _column(body, "Werte", true, 170)
	if Chronik.title() != "":
		right.add_child(Ui.label("„%s“" % Chronik.title(), 10, Ui.GOLD))
	var stats := [
		["Lebenspunkte", "%d" % roundi(Game.max_hp())],
		["Mana", "%d" % roundi(Game.max_mana())],
		["Nahkampf", "%.1f" % Game.sword_damage()],
		["Fernkampf", "%.1f" % Game.bow_damage()],
		["Kritisch", "%d%%" % roundi(Game.crit_chance() * 100.0)],
		["Rüstung", "%d  (-%d%%)" % [roundi(Game.defense()), roundi(Game.armor_reduction() * 100.0)]],
		["Blocken", "%d%%" % roundi(Game.block_chance() * 100.0)],
		["Tempo", "%d" % roundi(Game.move_speed())],
		["Zauberkraft", ("%.0f" % Game.spell_damage()) if Game.flags.get("feuerball", false) else "nicht erlernt"],
		["Skill-Grenze", "%d (steigt mit jedem Gebiet)" % roundi(Game.skill_cap())],
		["Splitter", "%d / 5" % Game.inv.get("splitter", 0)],
	]
	for st in stats:
		var row2 := HBoxContainer.new()
		var a := Ui.label(st[0], 9, Ui.TEXT_DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(a)
		row2.add_child(Ui.label(st[1], 9, Ui.TEXT))
		right.add_child(row2)
	var newb := _button("Wirklich neu starten?" if confirm_new else "Neues Spiel", func():
		if confirm_new:
			Game.new_game()
			close_menu()
			main.load_map("world", "start")
		else:
			confirm_new = true
			_build_menu())
	right.add_child(Control.new())
	right.add_child(newb)
	right.add_child(Ui.label("Musik: Tanner Helland (CC BY 4.0)", 7, Ui.TEXT_DIM))


var _preview_yaw := 0.4


func _preview_view(sz := Vector2(66, 86), face := false) -> Control:
	# Render at the real screen resolution (the UI itself is 480x270 and scaled up),
	# then show the texture shrunk into the small box -> sharp instead of pixelated.
	var svc := TextureRect.new()
	svc.custom_minimum_size = sz
	svc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	svc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.process_mode = Node.PROCESS_MODE_ALWAYS
	var k := clampf(float(DisplayServer.window_get_size().y) / 270.0, 2.0, 5.0)
	var sv := SubViewport.new()
	sv.size = Vector2i(roundi(sz.x * k), roundi(sz.y * k))
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.process_mode = Node.PROCESS_MODE_ALWAYS
	svc.add_child(sv)
	svc.texture = sv.get_texture()
	var root3 := Node3D.new()
	sv.add_child(root3)
	var px: Dictionary = main.view.make_preview()
	var fig: Node3D = px["node"]
	fig.rotation.y = _preview_yaw
	root3.add_child(fig)
	if px["ap"]:
		(px["ap"] as Node).process_mode = Node.PROCESS_MODE_ALWAYS
	var cam := Camera3D.new()
	cam.fov = 27.0
	cam.position = Vector3(0, 1.3, 5.6)
	root3.add_child(cam)
	cam.rotation.x = -atan2(1.3 - 1.0, 5.6)
	if face:
		cam.position = Vector3(0, 1.85, 3.1)
		cam.rotation.x = -atan2(1.85 - 1.65, 3.1)
	var floor_m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.75
	disc.bottom_radius = 0.8
	disc.height = 0.04
	floor_m.mesh = disc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.12, 0.1, 0.08)
	fm.metallic = 0.3
	fm.roughness = 0.5
	floor_m.material_override = fm
	floor_m.position.y = -0.02
	root3.add_child(floor_m)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.6, 0.5, 0)
	key.light_energy = 1.3
	root3.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.5, 2.2, -1.5)
	rim.light_color = Color(1.0, 0.85, 0.6)
	rim.light_energy = 2.0
	rim.omni_range = 6.0
	root3.add_child(rim)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.65)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	root3.add_child(we)
	# slow turntable; drag left/right to turn
	svc.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_preview_yaw += ev.relative.x * 0.03
			fig.rotation.y = _preview_yaw
		elif ev is InputEventScreenDrag:
			_preview_yaw += ev.relative.x * 0.03
			fig.rotation.y = _preview_yaw)
	return svc


var craft_sel := ""


## Character creation / appearance (Looks). Every change is applied at once and shows in the preview.
func _tab_look(body: Control) -> void:
	var l: Dictionary = Looks.get_look()
	var pv := _card(body, "", 0, false)
	pv.add_child(_preview_view(Vector2(120, 175)))
	var pf := _card(body, "", 0, false)
	pf.add_child(_preview_view(Vector2(100, 100), true))
	pf.add_child(Ui.label("Ziehen zum Drehen", 7, Ui.TEXT_DIM))
	var col := _column(body, "Dein Held", true, 170)
	if not Game.flags.get("look_done", false):
		var il := Ui.label("Gestalte das Aussehen deines Helden. Du kannst es später unter Optionen › Spiel ändern.", 7, Ui.TEXT_DIM)
		il.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(il)
	for f in Looks.FIELDS:
		var fid: String = f[0]
		if Looks.options(fid, str(l["sex"])).is_empty() and fid != "sex":
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var nl := Ui.label(str(f[1]), 8, Ui.TEXT)
		nl.custom_minimum_size = Vector2(52, 0)
		row.add_child(nl)
		var bl := _button("◀", func():
			var l2: Dictionary = Looks.get_look()
			Looks.step(l2, fid, -1)
			Looks.save_look(l2)
			_build_menu())
		bl.custom_minimum_size = Vector2(18, 0)
		row.add_child(bl)
		var vl := Ui.label(Looks.value_name(l, fid), 8, Ui.GOLD)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vl)
		var br := _button("▶", func():
			var l3: Dictionary = Looks.get_look()
			Looks.step(l3, fid, 1)
			Looks.save_look(l3)
			_build_menu())
		br.custom_minimum_size = Vector2(18, 0)
		row.add_child(br)
		col.add_child(row)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 4)
	brow.add_child(_button("Zufällig", func():
		var l4: Dictionary = Looks.get_look()
		Looks.randomize_look(l4)
		Looks.save_look(l4)
		_build_menu()))
	var done_b := _button("Fertig", func():
		Looks.save_look(Looks.get_look())
		Game.flags["look_done"] = true
		Game.save_game()
		close_menu())
	done_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(done_b)
	col.add_child(brow)


## Character values under the 3D figure: offence, defence, magic, extras, set bonuses.
func _hero_stats() -> Control:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	sc.add_child(v)
	var reduce := 1.0 - Game.damage_taken(100.0) / 100.0
	var rows := [
		["Leben", "%d" % roundi(Game.max_hp()), Color("ff8080")],
		["Mana", "%d" % roundi(Game.max_mana()), Color("80a8ff")],
		["Angriff", "%.0f" % Game.sword_damage(), Ui.TEXT],
		["Bogen", "%.0f" % Game.bow_damage(), Ui.TEXT],
		["Magie", "%.0f" % Game.spell_damage(), Ui.TEXT],
		["Kritisch", "%d %%" % roundi(Game.crit_chance() * 100.0), Ui.TEXT],
		["Rüstung", "%d" % roundi(Game.defense()), Ui.TEXT],
		["Schaden −", "%d %%" % roundi(reduce * 100.0), Ui.TEXT],
		["Block", "%d %%" % roundi(Game.block_chance() * 100.0), Ui.TEXT],
		["Tempo", "%d" % roundi(Game.move_speed()), Ui.TEXT],
	]
	for el in Game.RESISTS:
		var rv := Game.resist(el)
		rows.append(["Res. " + str(Game.RESISTS[el]), "%d %%" % roundi(rv * 100.0), {"fire": Color("ffa060"), "frost": Color("a0e0ff"), "poison": Color("a0e070"), "shadow": Color("c0a0ff")}[el] if rv > 0.0 else Ui.TEXT_DIM])
	for st in [["regen", "Manaregen", "+%.1f/s"], ["leech", "Lebensraub", "%d %%"], ["cdr", "Abklingzeit", "−%d %%"], ["luck", "Beuteglück", "+%d %%"]]:
		var val := Game.gear_stat(st[0])
		if val > 0.0:
			rows.append([st[1], st[2] % (val if st[0] == "regen" else roundf(val * 100.0)), Color("b8f0a0")])
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)
		var a := Ui.label(r[0], 7, Ui.TEXT_DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(Ui.label(r[1], 7, r[2]))
		v.add_child(h)
	var sets := Game.set_counts()
	for s in sets:
		var S: Dictionary = Items.SETS[s]
		var n: int = sets[s]
		var sl := Ui.label("%s (%d/4)" % [S["name"], n], 7, Color("70e0a0"))
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(sl)
		v.add_child(Ui.label(("✓ " if n >= 2 else "○ ") + "2: " + str(S["text2"]), 6, Color("b8f0a0") if n >= 2 else Ui.TEXT_DIM))
		v.add_child(Ui.label(("✓ " if n >= 4 else "○ ") + "4: " + str(S["text4"]), 6, Color("b8f0a0") if n >= 4 else Ui.TEXT_DIM))
	return sc


## Stat lines of an item, with the difference to what is equipped in that slot.
func _compare_rows(det: Control, id2: String) -> void:
	var d := Items.def(id2)
	var rar: String = Items.RARITY_NAMES[int(d.get("rarity", 0))]
	det.add_child(Ui.label("%s · %s" % [Items.SLOT_NAMES[d["slot"]], rar], 8, Ui.TEXT_DIM))
	var cur := str(Game.equip.get(d["slot"], ""))
	var cd := Items.def(cur) if cur != "" else {}
	var names := {"atk": "Angriff", "bow": "Bogen", "spell": "Magie", "def": "Rüstung", "block": "Block", "crit": "Kritisch", "hp": "Leben", "mana": "Mana", "regen": "Manaregen", "speed": "Tempo", "leech": "Lebensraub", "cdr": "Abklingzeit", "luck": "Beuteglück", "res_fire": "Feuerres.", "res_frost": "Frostres.", "res_poison": "Giftres.", "res_shadow": "Schattenres.", "res_all": "Alle Res."}
	for st in names:
		var v := float(d.get(st, 0.0))
		var cv := float(cd.get(st, 0.0))
		if v == 0.0 and cv == 0.0:
			continue
		var row := HBoxContainer.new()
		var a := Ui.label(names[st], 9, Ui.TEXT_DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		var pct: bool = st in ["block", "crit", "leech", "cdr", "luck", "res_fire", "res_frost", "res_poison", "res_shadow", "res_all"]
		row.add_child(Ui.label(("%d%%" % roundi(v * 100)) if pct else ("%+.0f" % v if st == "speed" else ("%.1f" % v if st == "regen" else "%d" % roundi(v))), 9, Ui.TEXT))
		var diff := v - cv
		if absf(diff) > 0.001:
			var dt := ("%+d%%" % roundi(diff * 100)) if pct else ("%+.1f" % diff if st == "regen" else "%+d" % roundi(diff))
			row.add_child(Ui.label("  " + dt, 8, Ui.GOOD if diff > 0 else Ui.BAD))
		det.add_child(row)
	if d.has("proc"):
		var pl := Ui.label("%d%% %s bei Treffer" % [roundi(Items.proc_chance(id2) * 100.0), Game.SPELLS[d["proc"]]["name"]], 8, Color("ffb070"))
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD
		det.add_child(pl)
	var cl := Ui.label("Vergleich mit: " + (Items.item_name(cur) if cur != "" else "nichts angelegt"), 7, Ui.TEXT_DIM)
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD
	cl.custom_minimum_size = Vector2(130, 0)
	det.add_child(cl)


func _tab_options(body0: Control) -> void:
	var st: Array = _subtabs(body0, "options", [["ton", "Ton & Grafik"], ["spiel", "Spiel"], ["koop", "Koop"], ["transfer", "Spielstand übertragen"]])
	var body: Control = st[1]
	match st[0]:
		"koop":
			var kc := _column(body, "Koop")
			_coop_section(kc)
			return
		"transfer":
			var tc := _column(body, "Spielstand übertragen")
			_transfer_section(tc)
			_wrap_labels(tc)
			return
		"spiel":
			_options_game(body)
			return
	var left := _column(body, "Lautstärke")
	for bus in Game.VOLUME_BUSES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var l := Ui.label(Game.VOLUME_BUSES[bus], 9)
		l.custom_minimum_size = Vector2(90, 0)
		row.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = Game.volumes[bus]
		sl.custom_minimum_size = Vector2(100, 14)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pct := Ui.label("%d%%" % roundi(Game.volumes[bus] * 100.0), 9, Ui.GOLD)
		pct.custom_minimum_size = Vector2(34, 0)
		var bname: String = bus
		sl.value_changed.connect(func(v: float):
			Game.set_volume(bname, v)
			pct.text = "%d%%" % roundi(v * 100.0)
			if bname == "Combat":
				Game.play_sfx("hit", 0.0)
			elif bname == "Ui":
				Game.play_sfx("select", 0.0))
		row.add_child(sl)
		row.add_child(pct)
		left.add_child(row)
	left.add_child(Ui.label("Grafik", 9, Ui.GOLD))
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 3)
	for q in 3:
		var qq: int = q
		var gb := _button(("● " if Game.gfx == qq else "") + Game.GFX_NAMES[qq], func():
			Game.set_gfx(qq)
			menu_msg = "Grafik: %s" % Game.GFX_NAMES[qq]
			_build_menu())
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grow.add_child(gb)
	left.add_child(grow)
	var gi := Ui.label("Niedrig läuft auf Handys am flüssigsten: geringere Auflösung, kürzere Sichtweite, ohne Schatten und Lichter.", 7, Ui.TEXT_DIM)
	gi.autowrap_mode = TextServer.AUTOWRAP_WORD
	left.add_child(gi)


func _options_game(body: Control) -> void:
	var right := _column(body, "Spiel")
	right.add_child(_button("Spiel speichern", func():
		Game.save_game()
		Game.play_sfx("chest", 0.0)
		menu_msg = "Spiel gespeichert (%s)." % Time.get_time_string_from_system().substr(0, 5)
		_build_menu()))
	var info := Ui.label("Das Spiel speichert außerdem automatisch beim Betreten neuer Orte, beim Schließen des Menüs und beim Beenden.", 8, Ui.TEXT_DIM)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(info)
	right.add_child(_button("Aussehen ändern", func():
		menu_tab = "look"
		menu_msg = ""
		_build_menu()))
	right.add_child(_button("Intro ansehen", func():
		close_menu()
		main.play_intro(false)))
	right.add_child(_button("Steuerung anpassen (Tastatur & Controller)", func():
		menu_tab = "keys"
		menu_msg = ""
		_build_menu()))
	right.add_child(Ui.label("Updates · installiert: %s" % Updater.NAME, 8, Ui.GOLD))
	if Updater.message != "":
		right.add_child(Ui.label(Updater.message, 7, Color("ffe080") if Updater.available() else Ui.TEXT_DIM))
	if Updater.state == "downloading":
		right.add_child(Ui.label("%d %%" % roundi(Updater.progress * 100.0), 8, Ui.TEXT))
	elif Updater.available():
		var notes := str(Updater.info.get("notes", ""))
		if notes != "":
			right.add_child(Ui.label(notes, 7, Ui.TEXT_DIM))
		right.add_child(_button("Jetzt installieren", func():
			Updater.install()
			_build_menu()))
	else:
		right.add_child(_button("Nach Updates suchen", func():
			Updater.check()
			menu_msg = "Suche nach Updates …"
			_build_menu()))
	var qa := _button(("☑" if Game.flags.get("quest_arrow", true) else "☐") + " Questpfeil anzeigen", func():
		Game.flags["quest_arrow"] = not Game.flags.get("quest_arrow", true)
		_build_menu())
	qa.alignment = HORIZONTAL_ALIGNMENT_LEFT
	right.add_child(qa)
	_wrap_labels(right)


func _wrap_labels(n: Node, clip := true) -> void:
	for c in n.get_children():
		if c is Label:
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elif c is Button and clip:
			(c as Button).clip_text = true
		_wrap_labels(c, clip)


func _tab_keys(body: Control) -> void:
	var kcol := _column(body, "Tastatur (PC)")
	var kh := Ui.label("Tippe auf eine Taste und drücke dann die neue. Esc bricht ab, ✕ entfernt die Belegung.", 7, Ui.TEXT_DIM)
	kcol.add_child(kh)
	for a in Game.KEY_ACTIONS:
		var act: String = a
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var nl := Ui.label(str(Game.KEY_ACTIONS[act][0]), 8, Ui.TEXT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nl)
		var ks: Array = Game.keys_of(act)
		for i in 2:
			var si: int = i
			var txt := "…" if (rebind == act and rebind_i == si) else (Game.key_name(int(ks[si])) if si < ks.size() else "–")
			var kb := _button(txt, func():
				rebind = act
				rebind_i = mini(si, Game.keys_of(act).size())
				menu_msg = "Drücke die neue Taste für „%s“ (Esc = abbrechen)." % Game.KEY_ACTIONS[act][0]
				_build_menu())
			kb.custom_minimum_size = Vector2(50, 0)
			kb.add_theme_font_size_override("font_size", 8)
			if rebind == act and rebind_i == si:
				kb.add_theme_color_override("font_color", Ui.GOLD)
			row.add_child(kb)
		var xb := _button("✕", func():
			if Game.keys_of(act).size() > 0:
				Game.unbind_key(act, Game.keys_of(act).size() - 1)
			_build_menu())
		xb.add_theme_font_size_override("font_size", 8)
		xb.custom_minimum_size = Vector2(16, 0)
		row.add_child(xb)
		kcol.add_child(row)
	kcol.add_child(_button("Standardbelegung", func():
		Game.default_keys()
		Game.save_settings()
		rebind = ""
		menu_msg = "Tastenbelegung zurückgesetzt."
		_build_menu()))
	var pcol := _column(body, "Controller (Xbox)")
	pcol.add_child(Ui.label("Fest: Linker Stick / Steuerkreuz = Laufen, Start = Menü. Im Menü: LB/RB Reiter, A wählen, B zurück. Wähle eine Aktion und drücke dann die neue Controller-Taste (Start = abbrechen).", 7, Ui.TEXT_DIM))
	for a in Game.PAD_ACTIONS:
		var pa: String = a
		var prow := HBoxContainer.new()
		var pl := Ui.label(str(Game.KEY_ACTIONS[pa][0]), 8, Ui.TEXT)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prow.add_child(pl)
		var waiting := pad_rebind == pa
		var pb := _button("…" if waiting else Game.pad_name(int(Game.pad_keys.get(pa, -1))), func():
			pad_rebind = pa
			rebind = ""
			menu_msg = "Drücke die neue Controller-Taste für „%s“ (Start = abbrechen)." % Game.KEY_ACTIONS[pa][0]
			_build_menu())
		pb.custom_minimum_size = Vector2(48, 0)
		pb.add_theme_font_size_override("font_size", 8)
		if waiting:
			pb.add_theme_color_override("font_color", Ui.GOLD)
		prow.add_child(pb)
		pcol.add_child(prow)
	pcol.add_child(_button("Standard-Controllerbelegung", func():
		Game.pad_keys = Game.PAD_ACTIONS.duplicate()
		Game.save_settings()
		pad_rebind = ""
		menu_msg = "Controller-Belegung zurückgesetzt."
		_build_menu()))
	_wrap_labels(kcol, false)
	_wrap_labels(pcol, false)


var pending_import := {}


func _transfer_section(col: VBoxContainer) -> void:
	col.add_child(Control.new())
	col.add_child(Ui.label("Spielstand übertragen (PC ↔ Handy)", 9, Ui.GOLD))
	if not pending_import.is_empty():
		var q := Ui.label("Diesen Spielstand übernehmen? %s. Dein jetziger Spielstand wird ersetzt (eine Sicherung bleibt auf dem Gerät)." % Game.save_summary(pending_import), 8, Color("ffd0a0"))
		q.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(q)
		col.add_child(_button("Ja, übernehmen", func():
			var d := pending_import
			pending_import = {}
			main.apply_transfer(d)))
		col.add_child(_button("Abbrechen", func():
			pending_import = {}
			_build_menu()))
		return
	var info := Ui.label("Kopiere den Spielstand-Code und schick ihn dir selbst, z. B. per Messenger oder E-Mail. Auf dem anderen Gerät kopierst du ihn und tippst auf „Code einfügen“.", 7, Ui.TEXT_DIM)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(info)
	col.add_child(_button("Code kopieren", func():
		Game.save_game()
		var code := Game.export_code()
		DisplayServer.clipboard_set(code)
		menu_msg = "Spielstand-Code kopiert (%d Zeichen). Füge ihn auf dem anderen Gerät unter Optionen → „Code einfügen“ ein." % code.length()
		Game.play_sfx("select", 0.0)
		_build_menu()))
	col.add_child(_button("Code einfügen", func():
		var d := Game.decode_code(DisplayServer.clipboard_get())
		if d.is_empty():
			menu_msg = "In der Zwischenablage ist kein gültiger Spielstand-Code."
		else:
			pending_import = d
		_build_menu()))
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		var fp := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("Valdrith-Spielstand.txt")
		col.add_child(_button("Als Datei auf den Desktop", func():
			Game.save_game()
			var f := FileAccess.open(fp, FileAccess.WRITE)
			if f:
				f.store_string(Game.export_code())
				f.close()
				menu_msg = "Gespeichert: " + fp
			else:
				menu_msg = "Konnte die Datei nicht schreiben."
			_build_menu()))
		col.add_child(_button("Datei vom Desktop laden", func():
			if not FileAccess.file_exists(fp):
				menu_msg = "Keine Datei „Valdrith-Spielstand.txt“ auf dem Desktop gefunden."
			else:
				var d := Game.decode_code(FileAccess.get_file_as_string(fp))
				if d.is_empty():
					menu_msg = "Die Datei enthält keinen gültigen Spielstand-Code."
				else:
					pending_import = d
			_build_menu()))
	if Net.active and not Net.peers.is_empty():
		var hl := Ui.label("Mit beiden Geräten im Koop? Dann geht es noch einfacher im Reiter „Spieler“.", 7, Ui.TEXT_DIM)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(hl)


func _tab_chronik(body: Control) -> void:
	# achievements
	var left := _column(body, "Erfolge (%d/%d)" % [Game.flags.get("ach", {}).size(), Chronik.ACH.size()])
	for a in Chronik.ACH:
		var ok := Chronik.done(a[0])
		var head := HBoxContainer.new()
		var nl := Ui.label(("✓ " if ok else "") + str(a[1]), 9, Color("ffd060") if ok else Ui.TEXT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		var goal := int(a[4])
		head.add_child(Ui.label("%d / %d" % [mini(Chronik.progress(a), goal), goal] if not ok else "erreicht", 7, Ui.TEXT_DIM))
		left.add_child(head)
		var dl := Ui.label(str(a[2]) + ((" Titel: „%s“." % a[5]) if str(a[5]) != "" else "") + ((" +%d Gold." % a[6]) if int(a[6]) > 0 else ""), 7, Ui.TEXT_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		left.add_child(dl)
	# bestiary
	var mid := _column(body, "Bestiarium (%d/%d)" % [Game.flags.get("best", {}).size(), Chronik.LORE.size()])
	var any := false
	for k in Chronik.LORE:
		var n := Chronik.kills_of(k)
		if n <= 0 and not Game.flags.get("best", {}).has(k):
			continue
		any = true
		var tier := Chronik.lore_tier(k)
		var nm: String = Chronik.kind_name(k)
		var head2 := HBoxContainer.new()
		var nl2 := Ui.label(nm, 9, Ui.TEXT)
		nl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head2.add_child(nl2)
		head2.add_child(Ui.label("%d besiegt%s" % [n, (" · Wissen %d" % tier) if tier > 0 else ""], 7, Color("c0d0ff") if tier > 0 else Ui.TEXT_DIM))
		mid.add_child(head2)
		var txt: String = Chronik.LORE[k]
		var et: Dictionary = Enemy.TYPES.get(k, MonsterAI.TYPES.get(k, {}))
		if tier >= 1 and not et.is_empty():
			txt += " Leben %d, Schaden %d (Grundwerte)." % [roundi(float(et["hp"])), roundi(float(et["dmg"]))]
		if tier >= 1 and Enemy.MATERIAL.has(k):
			txt += " Beute: %s." % Game.ITEM_NAMES.get(Enemy.MATERIAL[k][0], Enemy.MATERIAL[k][0])
		if tier > 0:
			txt += " Dein Schaden gegen sie: +%d %%." % (tier * 3)
		elif n > 0:
			txt += " (Ab 10 Siegen mehr Wissen.)"
		var dl2 := Ui.label(txt, 7, Ui.TEXT_DIM)
		dl2.autowrap_mode = TextServer.AUTOWRAP_WORD
		mid.add_child(dl2)
	var bb: Dictionary = Game.flags.get("best_boss", {})
	if not bb.is_empty():
		mid.add_child(Ui.label("Bezwungene Bosse", 9, Ui.GOLD))
		for bn in bb:
			mid.add_child(Ui.label("%s  ×%d" % [bn, int(bb[bn])], 7, Color("ff9a9a")))
	if not any:
		mid.add_child(Ui.label("Noch keine Monster besiegt.", 8, Ui.TEXT_DIM))
	# titles + companion + mount
	var right := _column(body, "Titel & Begleiter", true, 130)
	var cur := Chronik.title()
	right.add_child(Ui.label("Titel: " + (cur if cur != "" else "keiner"), 9, Ui.GOLD))
	var tl := Chronik.titles()
	if tl.is_empty():
		right.add_child(Ui.label("Erfolge schalten Titel frei.", 7, Ui.TEXT_DIM))
	for t in tl:
		var tt: String = t
		var b := _button(("● " if tt == cur else "") + tt, func():
			Game.flags["title"] = "" if Chronik.title() == tt else tt
			Game.play_sfx("select", 0.0)
			_build_menu())
		b.add_theme_font_size_override("font_size", 8)
		right.add_child(b)
	right.add_child(Control.new())
	right.add_child(Ui.label("Begleiter · Tierkunde %.1f" % Game.skills["tierkunde"], 9, Ui.GOLD))
	var pd: Dictionary = Game.flags.get("pet", {})
	if pd.is_empty():
		var hl := Ui.label("Schwäche ein Tier (Wolf, Kröte, Fledermaus, Spinne, Skorpion, Bär) unter 50 % Leben und drücke daneben Aktion, um es zu zähmen.", 7, Ui.TEXT_DIM)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(hl)
	else:
		right.add_child(Ui.label("%s – %s, Stufe %d" % [pd["name"], Enemy.TYPES[str(pd["kind"])]["name"], Companion.pet_level()], 8, Color("a0ffa0")))
		if main.pet and is_instance_valid(main.pet):
			right.add_child(Ui.label("Leben %d / %d · Biss %d" % [roundi(main.pet.hp), roundi(main.pet.max_hp), roundi(float(main.pet.cfg["dmg"]))], 7, Ui.TEXT_DIM))
		else:
			right.add_child(Ui.label("Ruht sich aus …", 7, Ui.TEXT_DIM))
		right.add_child(_button("Freilassen", func():
			main.release_pet()
			menu_msg = "Dein Begleiter kehrt in die Wildnis zurück."
			_build_menu()))
	right.add_child(Ui.label("Reittier", 9, Ui.GOLD))
	if int(Game.inv.get("zuegel", 0)) > 0:
		right.add_child(Ui.label("Reitwolf: Tempo ×%.2f. Taste T oder Knopf „Reiten“." % (1.65 + Game.skills["tierkunde"] / 400.0), 7, Ui.TEXT_DIM))
	else:
		var ml := Ui.label("Reitwolf-Zügel gibt es bei Krämern und in Tannfurt (1200 Gold).", 7, Ui.TEXT_DIM)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(ml)
	# endless rift leaderboard
	right.add_child(Control.new())
	right.add_child(Ui.label("Endloser Riss", 9, Ui.GOLD))
	if not main.tower_open():
		var tl2 := Ui.label("Öffnet sich, sobald der erste Riss geschlossen ist.", 7, Ui.TEXT_DIM)
		tl2.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(tl2)
	else:
		right.add_child(Ui.label("Deine tiefste Ebene: %d" % int(Game.flags.get("tower_best", 0)), 8, Color("d0a0ff")))
		var bd: Array = main.board()
		if bd.is_empty():
			right.add_child(Ui.label("Noch keine Einträge in der Bestenliste.", 7, Ui.TEXT_DIM))
		for i in bd.size():
			var en: Dictionary = bd[i]
			var who := str(en["n"]) + ((" + " + str(en["p"])) if str(en.get("p", "")) != "" else "")
			var el := Ui.label("%d. Ebene %d%s – %s (%s)" % [i + 1, int(en["f"]), (" · Z%d" % int(en["c"])) if int(en.get("c", 0)) > 0 else "", who, en.get("d", "")], 7, Ui.GOLD if i == 0 else Ui.TEXT)
			el.autowrap_mode = TextServer.AUTOWRAP_WORD
			right.add_child(el)
	# new game plus
	right.add_child(Control.new())
	right.add_child(Ui.label("Weltenherz-Modus" + ((" · Zyklus %d" % Game.ng()) if Game.ng() > 0 else ""), 9, Ui.GOLD))
	if Game.ng() > 0:
		right.add_child(Ui.label("Monster +%d Stufen, Legendär-Chance ×%.1f." % [Game.ng_bonus(), Game.ng_legend_mult()], 7, Ui.TEXT_DIM))
	if main.can_start_ng():
		var nb := _button("Wirklich neu beginnen?" if confirm_ng else "Zyklus %d beginnen" % (Game.ng() + 1), func():
			if confirm_ng:
				confirm_ng = false
				close_menu()
				main.start_ng()
			else:
				confirm_ng = true
				_build_menu())
		nb.add_theme_font_size_override("font_size", 8)
		right.add_child(nb)
		var nl3 := Ui.label("Alle Risse öffnen sich wieder, stärker. Du behältst Fähigkeiten, Ausrüstung, Gold, Ruf, Titel und Begleiter.", 7, Ui.TEXT_DIM)
		nl3.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(nl3)
	else:
		var nl4 := Ui.label("Wird freigeschaltet, wenn du den Urriss geschlossen hast.", 7, Ui.TEXT_DIM)
		nl4.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(nl4)


func _tab_rep(body: Control) -> void:
	var left := _column(body, "Fraktionen")
	for f in Factions.ORDER:
		var d: Dictionary = Factions.DATA[f]
		var rk := Factions.rank(f)
		var r := Factions.rep(f)
		var nx := Factions.next_at(f)
		var head := HBoxContainer.new()
		var nl := Ui.label(str(d["name"]), 10, d["col"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		head.add_child(Ui.label("%s · %d%s" % [Factions.RANKS[rk], r, (" / %d" % nx) if nx > 0 else ""], 9, Ui.TEXT))
		left.add_child(head)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 4)
		var lo: int = Factions.RANK_AT[rk]
		bar.min_value = 0
		bar.max_value = maxf(1.0, float((nx if nx > 0 else lo + 1) - lo))
		bar.value = float(r - lo) if nx > 0 else bar.max_value
		var fill := StyleBoxFlat.new()
		fill.bg_color = d["col"]
		bar.add_theme_stylebox_override("fill", fill)
		left.add_child(bar)
		var dl := Ui.label(str(d["desc"]) + " Bonus: " + str(d["perk"]) + (" (aktuell Rang %d)" % rk), 7, Ui.TEXT_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		left.add_child(dl)
	var gods := _column(body, "Götter & Segen (%d/6)" % Shrines.count(), true, 120)
	var act := Shrines.active()
	gods.add_child(Ui.label("Aktiv: " + (str(Shrines.GODS[act]["name"]) if act != "" else "kein Segen"), 9, Ui.GOLD))
	for g in Shrines.ORDER:
		var gd: Dictionary = Shrines.GODS[g]
		var known: bool = main.shrine_open(g)
		var st := "gesegnet" if Shrines.blessed(g) else ("Schrein offen" if known else "Gebiet %d" % (int(gd["region"]) + 1))
		gods.add_child(Ui.label(("● " if Shrines.is_on(g) else "") + "%s · %s" % [gd["name"], st], 8, gd["col"] if known else Ui.TEXT_DIM))
		var gl := Ui.label(str(gd["bless"]), 7, Ui.TEXT if Shrines.blessed(g) else Ui.TEXT_DIM)
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD
		gods.add_child(gl)
	var gh := Ui.label("Bestehe die Prüfung am Schrein eines Gottes. Nur ein Segen ist aktiv; wechseln kannst du an jedem bestandenen Schrein.", 7, Ui.TEXT_DIM)
	gh.autowrap_mode = TextServer.AUTOWRAP_WORD
	gods.add_child(gh)
	var right := _column(body, "Belohnungen", true, 110)
	right.add_child(Ui.label("Rang: " + Factions.title(), 9, Ui.GOLD))
	right.add_child(Ui.label("Ab Rang „Geehrt“ verkauft jede Fraktion ein besonderes Stück.", 7, Ui.TEXT_DIM))
	for f in Factions.ORDER:
		var d2: Dictionary = Factions.DATA[f]
		var rid: String = d2["reward"]
		right.add_child(_item_row(rid))
		var owned: bool = Game.flags.get("frew_" + f, false)
		var ok: bool = Factions.rank(f) >= 3 and not owned
		var ff: String = f
		var b := _button("Gekauft" if owned else ("%d Gold" % Factions.REWARD_PRICE if Factions.rank(f) >= 3 else "Ab „Geehrt“"), func():
			if int(Game.inv["gold"]) < Factions.REWARD_PRICE:
				menu_msg = "Nicht genug Gold."
			else:
				Game.inv["gold"] -= Factions.REWARD_PRICE
				Game.flags["frew_" + ff] = true
				Game.add_item(rid, 1, false)
				Game.play_sfx("victory", 0.0)
				menu_msg = "%s erhalten!" % Items.item_name(rid)
			_build_menu())
		b.disabled = not ok
		right.add_child(b)


var _net_hooked := false
var coop_addr := ""
var coop_code := ""


func _coop_section(col: VBoxContainer) -> void:
	if not _net_hooked:
		_net_hooked = true
		Net.changed.connect(func():
			if menu and menu_tab == "options":
				_build_menu())
	col.add_child(Control.new())
	col.add_child(Ui.label("Online-Koop (bis zu 4 Spieler)", 10, Ui.GOLD))
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 5)
	r1.add_child(Ui.label("Dein Name", 8))
	var name_in := LineEdit.new()
	name_in.text = Net.my_name
	name_in.max_length = 16
	name_in.custom_minimum_size = Vector2(110, 16)
	name_in.add_theme_font_size_override("font_size", 8)
	name_in.text_changed.connect(func(t: String):
		Net.my_name = t if t.strip_edges() != "" else "Held"
		Game.flags["net_name"] = Net.my_name)
	r1.add_child(name_in)
	col.add_child(r1)
	if not Net.active:
		var r0 := HBoxContainer.new()
		r0.add_theme_constant_override("separation", 5)
		r0.add_child(_button("Raum erstellen", func():
			Net.host_online()
			_build_menu()))
		var code_in := LineEdit.new()
		code_in.placeholder_text = "Raum-Code"
		code_in.max_length = 6
		code_in.text = coop_code
		code_in.custom_minimum_size = Vector2(70, 16)
		code_in.add_theme_font_size_override("font_size", 9)
		code_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_in.text_changed.connect(func(t: String): coop_code = t)
		r0.add_child(code_in)
		r0.add_child(_button("Mit Code beitreten", func():
			Net.join_online(code_in.text)
			_build_menu()))
		col.add_child(r0)
		var ex := Ui.label("Über das Internet ohne Portfreigabe: Einer erstellt einen Raum und schickt den 5-stelligen Code, die anderen geben ihn ein.", 7, Ui.TEXT_DIM)
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(ex)
		col.add_child(Ui.label("Oder direkt per IP (Heimnetz / Portfreigabe):", 7, Ui.TEXT_DIM))
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 5)
		r2.add_child(_button("Per IP hosten", func():
			Net.host_game()
			_build_menu()))
		var ip_in := LineEdit.new()
		ip_in.placeholder_text = "IP des Gastgebers"
		ip_in.text = coop_addr if coop_addr != "" else str(Game.flags.get("net_last_ip", ""))
		ip_in.custom_minimum_size = Vector2(100, 16)
		ip_in.add_theme_font_size_override("font_size", 8)
		ip_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ip_in.text_changed.connect(func(t: String): coop_addr = t)
		r2.add_child(ip_in)
		r2.add_child(_button("Beitreten", func():
			var a: String = ip_in.text
			Game.flags["net_last_ip"] = a
			Net.join_game(a)
			_build_menu()))
		col.add_child(r2)
	else:
		if Net.online and Net.room_code != "":
			col.add_child(Ui.label("Raum-Code: " + Net.room_code, 14, Ui.GOLD, true))
			if Net.is_host:
				col.add_child(_button("Code kopieren", func():
					DisplayServer.clipboard_set(Net.room_code)
					menu_msg = "Code %s kopiert." % Net.room_code
					_build_menu()))
		col.add_child(Ui.label("Gruppe: " + ", ".join(Net.player_names()), 8, Color("80e0ff")))
		if Net.is_host and Net.host_ips != "":
			var ipl := Ui.label(Net.host_ips, 8, Ui.TEXT)
			ipl.autowrap_mode = TextServer.AUTOWRAP_WORD
			col.add_child(ipl)
		col.add_child(_button("Koop verlassen", func():
			Net.leave_game()
			_build_menu()))
	if Net.status != "":
		var st := Ui.label(Net.status, 8, Color("c0ffc0"))
		st.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(st)
	var hint := Ui.label("Jeder behält seinen eigenen Helden, Beute und Spielstand. Der Gastgeber bestimmt die Welt und führt die Gruppe in Gewölbe.", 7, Ui.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(hint)


func _tab_quest(body0: Control) -> void:
	var qst: Array = _subtabs(body0, "quest", [["auftraege", "Aufträge"], ["aufgaben", "Tägliche & wöchentliche Aufgaben"], ["story", "Geschichte & Ausrüstung"]])
	var body: Control = qst[1]
	var n: int = main.regions_open()
	if qst[0] == "aufgaben":
		_tasks_column(body)
		return
	if qst[0] == "story":
		_story_column(body, n)
		return
	var left := _column(body, "Aufträge")
	var shown := 0
	# requests of wandering NPCs
	for k in range(n - 1, -1, -1):
		if k >= main.wanderer_quests.size():
			continue
		var st := int(Game.flags.get("wq_%d" % k, 0))
		if st != 1:
			continue
		var wq: Dictionary = main.wanderer_quests[k]
		var info := ""
		match str(wq["type"]):
			"fetch":
				info = "%d/%d %s, zurück zu %s" % [mini(int(Game.inv.get(wq["target"], 0)), int(wq["n"])), wq["n"], Story.GOOD_NAMES[wq["target"]], wq["name"]]
			"escort":
				info = "Begleite %s nach %s%s" % [wq["name"], main.escort_dest(k)["name"], "" if main.escort and main.escort.region_k == k else " (ansprechen zum Weitergehen)"]
			"bounty":
				info = "Erledigt, zurück zu %s" % wq["name"] if Game.flags.get("wq_%d_kill" % k, false) else "Erlege %s (rotes Zeichen auf der Karte)" % wq["boss_name"]
		var v2 := VBoxContainer.new()
		v2.add_theme_constant_override("separation", 0)
		v2.add_child(Ui.label("✧ " + str(wq["title"]), 9, Color("ffe080")))
		v2.add_child(Ui.label("%s · %s · %d Gold, %s +%.1f, Ausrüstung" % [info, main.regions[k]["name"], wq["gold"], Game.SKILL_NAMES[wq["skill"]], wq["xp"]], 7, Ui.TEXT_DIM))
		left.add_child(v2)
		shown += 1
	for k in range(n - 1, -1, -1):
		var qs: Array = main.region_quests[k]
		for i in qs.size():
			if Game.flags.get("q_%d_%d_done" % [k, i], false):
				continue
			var q: Dictionary = qs[i]
			var prog: int = main.quest_progress(k, i)
			var done := prog >= int(q["n"])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 5)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(v)
			v.add_child(Ui.label("%s  %d/%d" % [q["title"], prog, q["n"]], 9, Color("b8f0a0") if done else Ui.TEXT))
			var rw := "%s · %s · %d Gold, %s +%.1f%s" % [q["giver"], main.regions[k]["name"], q["gold"], Game.SKILL_NAMES[q["skill"]], q["xp"], ", Ausrüstung" if q["item"] else ""]
			var l2 := Ui.label(rw, 7, Ui.TEXT_DIM)
			v.add_child(l2)
			var kk := k
			var ii := i
			var b := _button("Abgeben", func():
				menu_msg = main.claim_quest(kk, ii)
				_build_menu())
			b.disabled = not done
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(b)
			left.add_child(row)
			shown += 1
	if shown == 0:
		left.add_child(Ui.label("Keine offenen Aufträge. Neue gibt es in jedem neuen Gebiet.", 8, Ui.TEXT_DIM))


func _story_column(body: Control, n: int) -> void:
	var right := _column(body, "Geschichte", true, 130)
	var ch: Dictionary = Story.CHAPTERS[main.chapter_of(maxi(0, n - 1))]
	if Abyss.unlocked():
		ch = Abyss.CHAPTER
	var tl := Ui.label(ch["title"], 9, Ui.GOLD, true)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(tl)
	var gl := Ui.label("Ziel: " + main.current_goal(), 8, Color("d8b8ff"))
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(gl)
	right.add_child(Ui.label("Gebiete: %d / %d  ·  Splitter: %d / 5" % [n, main.regions.size(), Game.inv.get("splitter", 0)], 8, Ui.TEXT))
	right.add_child(Control.new())
	right.add_child(Ui.label("Zauber (F / Zauber-Knopf wechselt)", 8, Ui.GOLD))
	for sp in Game.SPELL_ORDER:
		var known := Game.spell_known(sp)
		var sl := Ui.label(("◆ " if known else "◇ ") + str(Game.SPELLS[sp]["name"]) + ("" if known else " (Schriftrolle herstellen)"), 8, Ui.TEXT if known else Ui.TEXT_DIM)
		right.add_child(sl)
	right.add_child(Ui.label("Pfeile (R / Pfeil-Knopf wechselt)", 8, Ui.GOLD))
	for a in Game.ARROW_ORDER:
		right.add_child(Ui.label("%s: %d" % [Game.ARROWS[a][0], int(Game.inv.get(a, 0))], 8, Ui.TEXT if int(Game.inv.get(a, 0)) > 0 else Ui.TEXT_DIM))


func _tab_map(body: Control) -> void:
	var tex: Texture2D = main.map_texture()
	var holder := _card(body, "", 0, true)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_child(tr)
	var info := _column(body, "Valdrith", false, 150)
	for town in main.wdata["towns"]:
		var nm: String = town["name"]
		var seen: bool = Game.flags.get("town_" + nm, false) or nm == "Hollerbrunn"
		info.add_child(Ui.label(("◆ " if seen else "◇ ") + (nm if seen else "???"), 9, Color("a0d8ff") if seen else Ui.TEXT_DIM))
	var dg := 0
	for key in main.wdata["entrances"]:
		if Game.flags.get("found_" + key, false):
			dg += 1
	info.add_child(Control.new())
	info.add_child(Ui.label("Dungeons entdeckt: %d / %d" % [dg, main.wdata["entrances"].size()], 9, Color("ffb080")))
	info.add_child(Ui.label("Weltenherz-Splitter: %d / 5" % Game.inv.get("splitter", 0), 9, Ui.GOLD))
	info.add_child(Ui.label("Gebiete offen: %d / %d" % [main.regions_open(), main.regions.size()], 9, Color("d8b8ff")))
	var hint := Ui.label("Weiß: du · Blau: Städte · Orange: Dungeons · Violett: Risse, dunkel: versiegelt", 8, Ui.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.add_child(hint)


func _tab_travel(body: Control) -> void:
	var col := _column(body, "Wegstein")
	col.add_child(Ui.label("Reise zu einem Ort, den du schon kennst:", 9, Ui.TEXT_DIM))
	for town in main.wdata["towns"]:
		var nm: String = town["name"]
		if not (Game.flags.get("town_" + nm, false) or nm == "Hollerbrunn"):
			continue
		var tn := nm
		col.add_child(_button("➜  " + nm, func():
			close_menu()
			main.travel_to(tn)))


## Inventory: paper doll, bag grid and item details with compare / salvage.
func _tab_gear(body: Control) -> void:
	var doll := _card(body, "Ausgerüstet", 0, false)
	var grid_eq := GridContainer.new()
	grid_eq.columns = 2
	grid_eq.add_theme_constant_override("h_separation", 3)
	grid_eq.add_theme_constant_override("v_separation", 3)
	doll.add_child(grid_eq)
	for slot in ["helm", "amulett", "ruestung", "umhang", "waffe", "schild", "handschuhe", "ring", "stiefel", "bogen"]:
		var id: String = str(Game.equip.get(slot, ""))
		var sl := Ui.Slot.new(id, slot, 0, 26.0)
		sl.selected = (menu_sel_slot == slot and id != "")
		sl.tooltip_text = Items.SLOT_NAMES[slot] + (": " + Items.item_name(id) if id != "" else " (leer)")
		var slot_c: String = slot
		sl.pressed.connect(func():
			menu_sel = str(Game.equip.get(slot_c, ""))
			menu_sel_slot = slot_c if menu_sel != "" else ""
			Game.play_sfx("select", 0.0)
			_build_menu())
		grid_eq.add_child(sl)
	# live 3D preview of the hero with the current gear
	var pv := _card(body, "", 92, false)
	pv.add_child(_preview_view())
	pv.add_child(_hero_stats())
	# bag
	var bag := _card(body, "Gepäck")
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	sc.add_child(grid)
	var keys: Array = []
	for k in Game.inv:
		if Items.is_gear(k) and int(Game.inv[k]) > 0:
			keys.append(k)
	keys.sort_custom(func(x, y): return Items.def(x).get("rarity", 0) * 10 + Items.def(x).get("tier", 0) > Items.def(y).get("rarity", 0) * 10 + Items.def(y).get("tier", 0))
	for k in ["trank", "trank_klein", "manatrank", "kraft", "schutz", "fackel", "pfeile", "eisenpfeile", "feuerpfeile", "frostpfeile", "giftpfeile", "holz", "erz", "felle", "kraeuter", "pilze",
			"spinnenseide", "giftdruese", "frostkristall", "golemkern", "chitin", "sonnenstaub", "essenz", "rissglas", "schluessel",
			"zuegel", "boot", "seekarte", "perle", "festmarke", "angel", "forelle", "aal", "eisfisch", "goldkarpfen", "schattenfisch", "riesenhecht",
			"bratfisch", "aaleintopf", "eissuppe", "karpfen_gewuerzt", "schattenmahl", "festmahl"] + Farm.items():
		if int(Game.inv.get(k, 0)) > 0:
			keys.append(k)
	for k in Game.inv:
		if (Items.is_gem(str(k)) or Deco.is_item(str(k))) and int(Game.inv[k]) > 0:
			keys.append(k)
	var shown := 0
	for k in keys:
		var kk: String = k
		var sl2 := Ui.Slot.new(kk, "", int(Game.inv[kk]), 24.0)
		sl2.selected = menu_sel == kk and menu_sel_slot == ""
		sl2.pressed.connect(func():
			menu_sel = kk
			menu_sel_slot = ""
			Game.play_sfx("select", 0.0)
			_build_menu())
		grid.add_child(sl2)
		shown += 1
	for i in maxi(0, 20 - shown):
		grid.add_child(Ui.Slot.new("", "", 0, 24.0))
	var junk := _button("Alles Einfache zerlegen", func():
		menu_msg = Game.salvage_all_junk()
		menu_sel = ""
		Game.play_sfx("craft", 0.0)
		_build_menu())
	bag.add_child(junk)
	# details
	var detc := _card(body, "", 120, false)
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dsc.follow_focus = true
	detc.add_child(dsc)
	var det := VBoxContainer.new()
	det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det.add_theme_constant_override("separation", 2)
	dsc.add_child(det)
	# action buttons stay visible below the scrolling details
	var act := VBoxContainer.new()
	act.add_theme_constant_override("separation", 2)
	detc.add_child(act)
	if menu_sel == "" or (menu_sel_slot == "" and int(Game.inv.get(menu_sel, 0)) <= 0):
		var h := Ui.label("Tippe auf einen Gegenstand, um ihn anzusehen, anzulegen oder zu zerlegen.", 8, Ui.TEXT_DIM)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD
		h.custom_minimum_size = Vector2(112, 0)
		det.add_child(h)
		return
	var id2 := menu_sel
	var is_gear := Items.is_gear(id2)
	var nmcol: Color = Items.rarity_color(id2) if is_gear else Ui.TEXT
	var nl := Ui.label(Items.item_name(id2), 10, nmcol, false)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD
	nl.custom_minimum_size = Vector2(112, 0)
	det.add_child(nl)
	if not is_gear:
		var usable: bool = Game.USABLE.has(id2)
		det.add_child(Ui.label("Verbrauchsgut" if usable else ("Edelstein" if Items.is_gem(id2) else "Material"), 8, Ui.TEXT_DIM))
		if Items.is_gem(id2):
			var gs := Items.gem_stats(id2)
			var gl := []
			for k in gs:
				gl.append(("%s +%d%%" % [k, roundi(gs[k] * 100)]) if k == "crit" else ("%s +%d" % [k, roundi(gs[k])]))
			var gdl := Ui.label("Im Sockel: " + ", ".join(gl).replace("atk", "Angriff").replace("bow", "Bogen").replace("spell", "Magie").replace("mana", "Mana").replace("hp", "Leben").replace("def", "Rüstung").replace("crit", "Krit") + ". Drei gleiche lassen sich an der Werkbank zum nächsten Grad schleifen.", 8, Ui.TEXT)
			gdl.autowrap_mode = TextServer.AUTOWRAP_WORD
			gdl.custom_minimum_size = Vector2(112, 0)
			det.add_child(gdl)
		det.add_child(Ui.label("Anzahl: %d" % int(Game.inv.get(id2, 0)), 9))
		if usable:
			var ul := Ui.label(Game.USABLE[id2].replace("%%", "%"), 8, Ui.TEXT)
			ul.autowrap_mode = TextServer.AUTOWRAP_WORD
			ul.custom_minimum_size = Vector2(112, 0)
			det.add_child(ul)
			act.add_child(_button("Benutzen", func():
				menu_msg = Game.use_item(id2)
				_build_menu()))
		return
	var d := Items.def(id2)
	var rar: String = Items.RARITY_NAMES[int(d.get("rarity", 0))]
	det.add_child(Ui.label("%s · %s" % [Items.SLOT_NAMES[d["slot"]], rar], 8, Ui.TEXT_DIM))
	var cur := ""
	if menu_sel_slot == "":
		cur = str(Game.equip.get(d["slot"], ""))
	var cd := Items.def(cur) if cur != "" else {}
	var names := {"atk": "Angriff", "bow": "Bogen", "spell": "Magie", "def": "Rüstung", "block": "Block", "crit": "Kritisch", "hp": "Leben", "mana": "Mana", "regen": "Manaregen", "speed": "Tempo", "leech": "Lebensraub", "cdr": "Abklingzeit", "luck": "Beuteglück", "res_fire": "Feuerres.", "res_frost": "Frostres.", "res_poison": "Giftres.", "res_shadow": "Schattenres.", "res_all": "Alle Res."}
	for st in names:
		var v := float(d.get(st, 0.0))
		var cv := float(cd.get(st, 0.0))
		if v == 0.0 and cv == 0.0:
			continue
		var row := HBoxContainer.new()
		var a := Ui.label(names[st], 9, Ui.TEXT_DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		var pct: bool = st in ["block", "crit", "leech", "cdr", "luck", "res_fire", "res_frost", "res_poison", "res_shadow", "res_all"]
		row.add_child(Ui.label(("%d%%" % roundi(v * 100)) if pct else ("%+.0f" % v if st == "speed" else ("%.1f" % v if st == "regen" else "%d" % roundi(v))), 9, Ui.TEXT))
		if menu_sel_slot == "" and (cur != "" or v != 0.0):
			var diff := v - cv
			if absf(diff) > 0.001:
				var dt := ("%+d%%" % roundi(diff * 100)) if pct else ("%+.1f" % diff if st == "regen" else "%+d" % roundi(diff))
				var dl := Ui.label("  " + dt, 8, Ui.GOOD if diff > 0 else Ui.BAD)
				row.add_child(dl)
		det.add_child(row)
	if menu_sel_slot == "" and cur != "":
		var cl := Ui.label("Vergleich mit: " + Items.item_name(cur), 7, Ui.TEXT_DIM)
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD
		cl.custom_minimum_size = Vector2(112, 0)
		det.add_child(cl)
	if d.has("set"):
		var S: Dictionary = Items.SETS[d["set"]]
		var have := int(Game.set_counts().get(d["set"], 0))
		var stl := Ui.label("%s (%d/4 angelegt)\n2 Teile: %s\n4 Teile: %s" % [S["name"], have, S["text2"], S["text4"]], 7, Items.RARITY_COLORS[5])
		stl.autowrap_mode = TextServer.AUTOWRAP_WORD
		stl.custom_minimum_size = Vector2(112, 0)
		det.add_child(stl)
	# sockets
	var codes := Items.socket_codes(id2)
	var where := menu_sel_slot
	if codes.size() > 0 or Items.max_sockets(id2) > 0:
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 3)
		srow.add_child(Ui.label("Sockel:", 8, Ui.TEXT_DIM))
		for c in codes:
			var cc: String = c
			var lbl := Ui.label("◇" if cc == "_" else "◆", 10, Color(0.6, 0.6, 0.65) if cc == "_" else Items.GEMS[Items.gem_type_of_code(cc.substr(0, 1))]["col"])
			srow.add_child(lbl)
		if codes.is_empty():
			srow.add_child(Ui.label("keine", 8, Ui.TEXT_DIM))
		det.add_child(srow)
		if codes.has("_"):
			var gems := []
			for k in Game.inv:
				if Items.is_gem(str(k)) and int(Game.inv[k]) > 0:
					gems.append(str(k))
			gems.sort()
			for gid in gems.slice(0, 4):
				var gg: String = gid
				var gb := _button("Einsetzen: " + Items.gem_name(gg), func():
					menu_msg = Game.socket_gem(id2, gg, where)
					menu_sel = "" if where == "" else str(Game.equip.get(where, ""))
					_build_menu())
				gb.add_theme_font_size_override("font_size", 8)
				gb.clip_text = true
				gb.custom_minimum_size = Vector2(100, 0)
				det.add_child(gb)
		if codes.size() < Items.max_sockets(id2):
			var scl := Ui.label("Neuer Sockel kostet " + Game.socket_cost_text(id2), 7, Ui.TEXT_DIM)
			scl.autowrap_mode = TextServer.AUTOWRAP_WORD
			scl.custom_minimum_size = Vector2(100, 0)
			det.add_child(scl)
			var sbb := _button("Sockel bohren", func():
				menu_msg = Game.add_socket(id2, where)
				menu_sel = "" if where == "" else str(Game.equip.get(where, ""))
				_build_menu())
			sbb.add_theme_font_size_override("font_size", 8)
			sbb.clip_text = true
			sbb.custom_minimum_size = Vector2(100, 0)
			det.add_child(sbb)
	det.add_child(Ui.label("Wert: %d Gold" % Game.sell_price(id2), 8, Color("ffd860")))
	if menu_sel_slot != "":
		if menu_sel_slot != "waffe" and menu_sel_slot != "bogen":
			var sl_name := menu_sel_slot
			act.add_child(_button("Ablegen", func():
				Game.unequip(sl_name)
				menu_sel = ""
				menu_sel_slot = ""
				_build_menu()))
		return
	act.add_child(_button("Anlegen", func():
		Game.equip_item(id2)
		Game.play_sfx("select", 0.0)
		menu_sel = ""
		_build_menu()))
	var y := Game.salvage_yield(id2)
	var yt := []
	for k in y:
		yt.append("%d %s" % [y[k], Game.ITEM_NAMES.get(k, k)])
	var yl := Ui.label("Zerlegen ergibt: " + ", ".join(yt), 7, Ui.TEXT_DIM)
	yl.autowrap_mode = TextServer.AUTOWRAP_WORD
	yl.custom_minimum_size = Vector2(112, 0)
	det.add_child(yl)
	var sb := _button("Zerlegen", func():
		menu_msg = Game.salvage(id2)
		Game.play_sfx("craft", 0.0)
		if int(Game.inv.get(id2, 0)) <= 0:
			menu_sel = ""
		_build_menu())
	sb.add_theme_font_size_override("font_size", 8)
	act.add_child(sb)
	if menu_shop != "":
		act.add_child(_button("Verkaufen (+%d)" % Game.sell_price(id2), func():
			menu_msg = Game.sell(id2)
			if int(Game.inv.get(id2, 0)) <= 0:
				menu_sel = ""
			_build_menu()))


func _tasks_column(body: Control) -> void:
	var col := _column(body, "Tägliche & wöchentliche Aufgaben", true, 125)
	for weekly in [false, true]:
		col.add_child(Ui.label("Diese Woche" if weekly else "Heute", 9, Ui.GOLD))
		var tl: Array = Events.tasks(weekly)
		for i in tl.size():
			var t: Dictionary = tl[i]
			var pr := Events.progress(t)
			var row := HBoxContainer.new()
			var l := Ui.label("%s (%d/%d)" % [t["text"], pr, int(t["goal"])], 8, Ui.TEXT_DIM if t["claimed"] else (Color("b8f0a0") if pr >= int(t["goal"]) else Ui.TEXT))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			if not t["claimed"] and pr >= int(t["goal"]):
				var wk: bool = weekly
				var ti: int = i
				var b := _button("Abholen", func():
					menu_msg = main.claim_task(wk, ti)
					_build_menu())
				b.add_theme_font_size_override("font_size", 8)
				row.add_child(b)
			elif t["claimed"]:
				row.add_child(Ui.label("✓", 9, Color("80e080")))
			col.add_child(row)
	var hl := Ui.label("Täglich: Gold, Essenz, 2 Festmarken. Wöchentlich: mehr Gold, ein Edelstein, 8 Festmarken. Neue Aufgaben gibt es jeden Tag und jeden Montag.", 7, Ui.TEXT_DIM)
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(hl)


func _tab_arena(body: Control) -> void:
	var left := _column(body, "Arena von Westmark", true, 150)
	left.add_child(Ui.label("Dein Rang: %d / %d" % [Arena.rank(), Arena.CHAMPIONS.size()], 9, Ui.GOLD))
	var il := Ui.label("Besiege die Champions der Reihe nach. Jeder Sieg bringt Gold und hebt deinen Rang. Bereits besiegte Champions kannst du jederzeit erneut fordern.", 7, Ui.TEXT_DIM)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD
	left.add_child(il)
	for i in Arena.CHAMPIONS.size():
		var cd: Array = Arena.CHAMPIONS[i]
		var row := HBoxContainer.new()
		var nm := Ui.label("%d. %s" % [i + 1, cd[0]], 8, Ui.TEXT if i <= Arena.rank() else Ui.TEXT_DIM)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var ci: int = i
		var b := _button("Kämpfen · +%d Gold" % Arena.PRICE_RANK[i + 1], func():
			close_menu()
			main.arena_fight(ci))
		b.add_theme_font_size_override("font_size", 8)
		b.disabled = i > Arena.rank() or Net.client()
		row.add_child(b)
		left.add_child(row)
	var right := _column(body, "Gegen Mitspieler", true, 110)
	var pl := Ui.label("Duelle und Handel mit deinen Koop-Partnern findest du im Reiter „Spieler“.", 8, Ui.TEXT_DIM)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(pl)


func _tab_players(body: Control) -> void:
	if not Net.active or Net.peers.is_empty():
		body.add_child(Ui.label("Niemand verbunden. Starte oder betritt ein Koop-Spiel (Optionen).", 9, Ui.TEXT_DIM))
		return
	# duels
	var dcol := _column(body, "Duell", true, 100)
	if main.duel_in >= 0:
		dcol.add_child(Ui.label("%s fordert dich heraus!" % Net.peer_name(main.duel_in), 8, Ui.GOLD))
		dcol.add_child(_button("Annehmen", func():
			main.duel_answer(true)
			close_menu()))
		dcol.add_child(_button("Ablehnen", func():
			main.duel_answer(false)
			_build_menu()))
	elif not main.duel.is_empty():
		dcol.add_child(Ui.label("Duell %s · %d s" % ["läuft" if main.duel["state"] == "on" else "angefragt", ceili(float(main.duel["t"]))], 8, Ui.TEXT))
	else:
		for pid in Net.peers:
			var p: int = pid
			dcol.add_child(_button("%s fordern" % Net.peer_name(p), func():
				main.duel_invite(p)
				menu_msg = "Duell-Anfrage gesendet."
				_build_menu()))
	var dl := Ui.label("Ihr müsst auf derselben Karte sein. Schaden ist halbiert, niemand stirbt: Wer unter 15 % Leben fällt, verliert.", 7, Ui.TEXT_DIM)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD
	dcol.add_child(dl)
	dcol.add_child(Ui.label("Spielstand übertragen", 8, Ui.GOLD))
	if not main.save_in.is_empty():
		dcol.add_child(Ui.label("Von %s: %s" % [Net.peer_name(int(main.save_in["peer"])), Game.save_summary(main.save_in["data"])], 7, Color("ffd0a0")))
		dcol.add_child(_button("Prüfen & übernehmen", func():
			pending_import = main.save_in["data"]
			main.save_in = {}
			menu_tab = "options"
			_build_menu()))
	for pid in Net.peers:
		var p3: int = pid
		var tb2 := _button("Meinen an %s senden" % Net.peer_name(p3), func():
			main.send_save(p3)
			menu_msg = "Spielstand wird an %s gesendet …" % Net.peer_name(p3)
			_build_menu())
		tb2.add_theme_font_size_override("font_size", 8)
		dcol.add_child(tb2)
	# trade: own bag
	var bag := _column(body, "Rucksack")
	var keys: Array = Game.inv.keys()
	keys.sort()
	for k in keys:
		var ks := str(k)
		if Home.KEEP_OUT.has(ks) or int(Game.inv[k]) - int(main.trade_out["items"].get(ks, 0)) <= 0:
			continue
		var row := _item_row(ks, int(Game.inv[k]) - int(main.trade_out["items"].get(ks, 0)))
		var b := _button("+1", func():
			main.trade_out["items"][ks] = int(main.trade_out["items"].get(ks, 0)) + 1
			_build_menu())
		b.add_theme_font_size_override("font_size", 8)
		row.add_child(b)
		bag.add_child(row)
	# trade: offer + incoming
	var oc := _column(body, "Handel", true, 115)
	oc.add_child(Ui.label("Dein Angebot:", 8, Ui.GOLD))
	for id in main.trade_out["items"]:
		var iid: String = id
		var r2 := HBoxContainer.new()
		var il := Ui.label("%d× %s" % [int(main.trade_out["items"][id]), Items.item_name(iid)], 8, Ui.TEXT)
		il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		il.autowrap_mode = TextServer.AUTOWRAP_WORD
		r2.add_child(il)
		var rb := _button("−", func():
			main.trade_out["items"][iid] = int(main.trade_out["items"][iid]) - 1
			if int(main.trade_out["items"][iid]) <= 0:
				main.trade_out["items"].erase(iid)
			_build_menu())
		rb.add_theme_font_size_override("font_size", 8)
		r2.add_child(rb)
		oc.add_child(r2)
	var prow := HBoxContainer.new()
	prow.add_child(Ui.label("Preis: %d" % int(main.trade_out["price"]), 8, Ui.TEXT))
	for st in [-100, -10, 10, 100]:
		var sv: int = st
		var pb := _button(("%+d" % sv), func():
			main.trade_out["price"] = maxi(0, int(main.trade_out["price"]) + sv)
			_build_menu())
		pb.add_theme_font_size_override("font_size", 7)
		prow.add_child(pb)
	oc.add_child(prow)
	for pid in Net.peers:
		var p2: int = pid
		var sb := _button("An %s senden" % Net.peer_name(p2), func():
			main.trade_send(p2)
			_build_menu())
		sb.add_theme_font_size_override("font_size", 8)
		sb.disabled = main.trade_out["items"].is_empty()
		oc.add_child(sb)
	if not main.trade_in.is_empty():
		var ti: Dictionary = main.trade_in
		oc.add_child(Ui.label("Angebot von %s:" % Net.peer_name(int(ti["peer"])), 8, Ui.GOLD))
		for id in ti["items"]:
			oc.add_child(Ui.label("%d× %s" % [int(ti["items"][id]), Items.item_name(str(id))], 8, Ui.TEXT))
		oc.add_child(Ui.label("für %d Gold" % int(ti["price"]), 8, Ui.TEXT))
		var ar := HBoxContainer.new()
		ar.add_child(_button("Annehmen", func():
			main.trade_answer(true)
			_build_menu()))
		ar.add_child(_button("Ablehnen", func():
			main.trade_answer(false)
			_build_menu()))
		oc.add_child(ar)


func _tab_event(body: Control) -> void:
	var sd: Dictionary = Events.SEASONS[Events.season()]
	var left := _column(body, str(sd["name"]), true, 110)
	var il := Ui.label(str(sd["intro"]), 8, sd["col"])
	il.autowrap_mode = TextServer.AUTOWRAP_WORD
	left.add_child(il)
	left.add_child(Ui.label("Festmarken: %d" % Events.tokens(), 9, Ui.GOLD))
	if main.egame.is_empty():
		left.add_child(_button(str(sd["game"]) + " starten", func():
			main.start_event_game()
			close_menu()))
	else:
		left.add_child(Ui.label("Läuft: %d/%d · %d s" % [int(main.egame["n"]), int(main.egame["goal"]), ceili(float(main.egame["t"]))], 8, Ui.TEXT))
	var mid := _column(body, "Festmarken-Stand", true, 110)
	var names := {"essenz5": "5 Essenz", "gem": "Edelstein (deine Stufe)", "set": "Set-Teil (deine Stufe)", "title": "Titel „%s“" % sd["title"]}
	for it in Events.SHOP:
		var row := HBoxContainer.new()
		var l := Ui.label(str(names[it[0]]), 8, Ui.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var iid: String = it[0]
		var pr: int = it[1]
		var b := _button("%d Marken" % pr, func():
			menu_msg = main.buy_event(iid, pr)
			_build_menu())
		b.add_theme_font_size_override("font_size", 8)
		b.disabled = Events.tokens() < pr
		row.add_child(b)
		mid.add_child(row)
	_tasks_column(body)


var talent_sel := ""


func _tab_talents(body: Control) -> void:
	var holder := _card(body, "", 0, true)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tree := TalentTreeView.new()
	tree.sel = talent_sel
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.custom_minimum_size = Vector2(250, 190)
	holder.add_child(tree)
	tree.selected.connect(func(id: String):
		talent_sel = id
		Game.play_sfx("select", 0.0)
		_build_menu())
	tree.learned.connect(func(id: String):
		talent_sel = id
		menu_msg = Talents.learn(id)
		_build_menu())
	var right := _column(body, "Punkte & Boni", true, 120)
	right.add_child(Ui.label("Freie Talentpunkte: %d" % Talents.free_points(), 9, Ui.GOLD if Talents.free_points() > 0 else Ui.TEXT))
	if talent_sel != "" and Talents.LIST.has(talent_sel):
		var td: Array = Talents.LIST[talent_sel]
		var trk := Talents.rank(talent_sel)
		right.add_child(Ui.label("%s  %d/%d" % [td[2], trk, int(td[5])], 9, TalentTreeView.BR_COL[td[0]].lightened(0.3)))
		var dl := Ui.label(Talents.describe(talent_sel, maxi(1, trk)), 7, Color("b8f0a0") if trk > 0 else Ui.TEXT)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(dl)
		if trk < int(td[5]):
			var nx := Ui.label("Nächster Rang: " + Talents.describe(talent_sel, trk + 1), 7, Ui.TEXT_DIM)
			nx.autowrap_mode = TextServer.AUTOWRAP_WORD
			right.add_child(nx)
		var lb := _button("Lernen", func():
			menu_msg = Talents.learn(talent_sel)
			_build_menu())
		lb.disabled = not Talents.can_learn(talent_sel)
		right.add_child(lb)
	else:
		var hl := Ui.label("Tippe auf ein Talent für Infos, ein zweites Mal lernt es.", 7, Ui.TEXT_DIM)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(hl)
	var il := Ui.label("Jeder geschlossene Riss gibt 1 Punkt (bisher %d)." % Talents.earned(), 7, Ui.TEXT_DIM)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(il)
	var rb := _button("Neu verteilen (%d Gold)" % Talents.respec_cost(), func():
		menu_msg = Talents.respec()
		_build_menu())
	rb.add_theme_font_size_override("font_size", 7)
	rb.disabled = Talents.spent() == 0
	right.add_child(rb)
	var pl := Ui.label("Bei Fertigkeit 25, 50 und 75 wählst du je einen von zwei Boni.", 7, Ui.TEXT_DIM)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(pl)
	var order: Array = Game.SKILL_ORDER.duplicate()
	order.sort_custom(func(a, b): return (Talents.perk_open(a) >= 0) and not (Talents.perk_open(b) >= 0))
	for sk in order:
		if not Talents.PERKS.has(sk):
			continue
		var sks: String = sk
		var ch := Talents.perk_choices(sks)
		var steps := []
		for i in Talents.PERK_AT.size():
			var c := str(ch[i])
			steps.append("%d: %s" % [int(Talents.PERK_AT[i]), Talents.PERKS[sks][0 if c == "a" else 1][0] if c != "" else ("offen" if float(Game.skills[sks]) >= Talents.PERK_AT[i] else "–")])
		right.add_child(Ui.label("%s (%d)" % [Game.SKILL_NAMES[sks], floori(float(Game.skills[sks]))], 7, Ui.GOLD if Talents.perk_open(sks) >= 0 else Ui.TEXT))
		var stl := Ui.label(" · ".join(steps), 6, Ui.TEXT_DIM)
		stl.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(stl)
		if Talents.perk_open(sks) >= 0:
			var prow := VBoxContainer.new()
			prow.add_theme_constant_override("separation", 1)
			for ab in ["a", "b"]:
				var abs_: String = ab
				var pd: Array = Talents.PERKS[sks][0 if ab == "a" else 1]
				var b2 := _button("%s: %s +%s" % [pd[0], Talents.stat_name(str(pd[1])), Talents.value_text(str(pd[1]), float(pd[2]))], func():
					menu_msg = Talents.choose_perk(sks, abs_)
					_build_menu())
				b2.add_theme_font_size_override("font_size", 6)
				b2.clip_text = true
				b2.custom_minimum_size.x = 10
				prow.add_child(b2)
			right.add_child(prow)


## Tavern game state against an NPC.
var tav := {"game": "", "stake": 10, "opp": ""}


func _die_text(d: Array) -> String:
	var out := ""
	for v in d:
		out += "[%d] " % int(v)
	return out.strip_edges()


func _card_btn(c: Array, cb: Callable, enabled := true) -> Button:
	var b := TavernView.Card.new(c, false, 0, false)
	b.tooltip_text = Tavern.card_name(c) + "\n%s sticht %s" % [Tavern.SUIT_NAMES[c[0]], Tavern.SUIT_NAMES[Tavern.BEATS[c[0]]]]
	b.pressed.connect(cb)
	b.disabled = not enabled
	return b


func _tav_settle(res: int) -> void:
	var st: int = tav["stake"]
	if res > 0:
		Game.inv["gold"] += st
		Chronik.count("tavern_wins")
		Game.play_sfx("victory", 0.0)
		tav["msg"] = "Du gewinnst %d Gold!" % st
	elif res < 0:
		Game.inv["gold"] = maxi(0, int(Game.inv["gold"]) - st)
		Game.play_sfx("hurt", 0.0)
		tav["msg"] = "%s gewinnt. Du verlierst %d Gold." % [tav["opp"], st]
	else:
		tav["msg"] = "Unentschieden. Jeder behält seinen Einsatz."
	tav["phase"] = "done"


func _tab_tavern(body: Control) -> void:
	var left := _column(body, "Spieltisch", true, 95)
	if tav["opp"] == "":
		tav["opp"] = Tavern.OPPONENTS[randi() % Tavern.OPPONENTS.size()]
	left.add_child(Ui.label("Gegenüber: " + str(tav["opp"]), 9, Ui.GOLD))
	left.add_child(Ui.label("Einsatz:", 8, Ui.TEXT_DIM))
	var srow := HBoxContainer.new()
	for st in Tavern.STAKES:
		var sv: int = st
		var sb := _button(str(sv), func():
			tav["stake"] = sv
			_build_menu())
		sb.add_theme_font_size_override("font_size", 8)
		sb.disabled = int(Game.inv["gold"]) < sv or (tav.get("phase", "") not in ["", "done"])
		if tav["stake"] == sv:
			sb.add_theme_color_override("font_color", Ui.GOLD)
		srow.add_child(sb)
	left.add_child(srow)
	var can: bool = int(Game.inv["gold"]) >= int(tav["stake"]) and tav.get("phase", "") in ["", "done"]
	var bd := _button("Knochenwürfel", func():
		tav["game"] = "dice"
		tav.erase("msg")
		tav["pd"] = Tavern.roll()
		tav["nd"] = Tavern.roll()
		tav["hold"] = [false, false, false, false, false]
		_dice_start()
		tav["phase"] = "reroll"
		tav["msg"] = "Wähle Würfel zum Behalten, dann einmal nachwürfeln."
		_build_menu())
	bd.disabled = not can
	left.add_child(bd)
	var bc := _button("Runenkarten", func():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var dk := Tavern.deck(rng)
		tav["game"] = "cards"
		tav.erase("msg")
		tav["ph"] = dk.slice(0, 5)
		tav["nh"] = dk.slice(5, 10)
		tav["round"] = 0
		tav["score"] = [0, 0]
		tav["table"] = []
		tav["phase"] = "cards"
		tav["log"] = []
		tav["tricks"] = []
		Game.play_sfx("card", 0.05)
		_npc_lead()
		_build_menu())
	bc.disabled = not can
	left.add_child(bc)
	var rl := Ui.label("Knochenwürfel: einmal nachwürfeln. Fünfling > Vierling > Full House > Straße > Drilling > zwei Paare > Paar.", 7, Ui.TEXT_DIM)
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD
	left.add_child(rl)
	var rl2 := Ui.label("Runenkarten: 3 Stiche. Die Rune mit Vorrang sticht (Pfeil), sonst der höhere Wert.", 7, Ui.TEXT_DIM)
	rl2.autowrap_mode = TextServer.AUTOWRAP_WORD
	left.add_child(rl2)
	left.add_child(TavernView.SuitCircle.new())
	var mid := _column(body, "Knochenwürfel" if tav["game"] == "dice" else ("Runenkarten" if tav["game"] == "cards" else "Spiel"), true, 150)
	var t0: int = tav.get("roll_t", 0)
	match str(tav["game"]):
		"dice":
			var nl := Ui.label("%s · %s" % [tav["opp"], Tavern.rank_name(tav["nd"])], 8, Ui.TEXT_DIM)
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mid.add_child(nl)
			mid.add_child(TavernView.dice_row(tav["nd"], true, t0, tav.get("mask_n", [])))
			TavernView.reveal(nl, t0)
			var tray := ColorRect.new()
			tray.color = Color(0.32, 0.2, 0.1, 0.5)
			tray.custom_minimum_size = Vector2(0, 1)
			mid.add_child(tray)
			mid.add_child(TavernView.dice_row(tav["pd"], false, t0, tav.get("mask_p", []), tav["hold"],
				func(di: int):
					tav["hold"][di] = not tav["hold"][di]
					Game.play_sfx("select", 0.0)
					_build_menu()) if tav["phase"] == "reroll" else TavernView.dice_row(tav["pd"], false, t0, tav.get("mask_p", []), tav["hold"]))
			var pl := Ui.label("Du · " + Tavern.rank_name(tav["pd"]), 9, Ui.GOLD)
			pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mid.add_child(pl)
			TavernView.reveal(pl, t0)
			if tav["phase"] == "reroll":
				var hint := Ui.label("Tippe Würfel an, die du behalten willst.", 7, Ui.TEXT_DIM)
				hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				mid.add_child(hint)
				var brow := HBoxContainer.new()
				brow.alignment = BoxContainer.ALIGNMENT_CENTER
				brow.add_child(_button("Nachwürfeln", func():
					_dice_reroll(true)
					_build_menu()))
				brow.add_child(_button("Stehen lassen", func():
					_dice_reroll(false)
					_build_menu()))
				mid.add_child(brow)
		"cards":
			mid.add_child(Ui.label("Stiche: Du %d · %s %d · Runde %d/3" % [tav["score"][0], tav["opp"], tav["score"][1], mini(3, int(tav["round"]) + 1)], 8, Ui.GOLD))
			var tricks: Array = tav.get("tricks", [])
			var tt: int = tav.get("trick_t", 0)
			if tav["phase"] == "done" and not tricks.is_empty():
				if tav.has("msg"):
					var em := Ui.label(str(tav["msg"]), 10, Color("b8f0a0"))
					em.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					em.autowrap_mode = TextServer.AUTOWRAP_WORD
					mid.add_child(em)
					TavernView.reveal(em, tt, 350)
				var last2: Array = tricks[tricks.size() - 1]
				mid.add_child(TavernView.trick(last2[0], last2[1], "Du", str(tav["opp"]), tt))
				var hist2 := HBoxContainer.new()
				hist2.alignment = BoxContainer.ALIGNMENT_CENTER
				hist2.add_theme_constant_override("separation", 4)
				for i in tricks.size():
					hist2.add_child(TavernView.trick(tricks[i][0], tricks[i][1], "Stich %d" % (i + 1), "", 0, true))
				mid.add_child(hist2)
				_tavern_pvp(body)
				return
			# opponent hand (backs)
			var orow := HBoxContainer.new()
			orow.alignment = BoxContainer.ALIGNMENT_CENTER
			orow.add_theme_constant_override("separation", -10)
			for i in tav["nh"].size():
				var bk := TavernView.Card.new([], true, 0, true, 0.55)
				bk.disabled = true
				bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
				orow.add_child(bk)
			mid.add_child(orow)
			# table: last trick or the led card
			if tav.has("npc_card"):
				var lead := VBoxContainer.new()
				lead.alignment = BoxContainer.ALIGNMENT_CENTER
				var ll := Ui.label("%s spielt aus:" % tav["opp"], 7, Ui.TEXT_DIM)
				ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lead.add_child(ll)
				var lc := TavernView.Card.new(tav["npc_card"], false, tav.get("lead_t", 0), true)
				lc.disabled = true
				lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
				lc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				lead.add_child(lc)
				var wl := Ui.label("Welche deiner Karten sticht sie?", 7, Ui.TEXT_DIM)
				wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lead.add_child(wl)
				mid.add_child(lead)
			elif not tricks.is_empty():
				var last: Array = tricks[tricks.size() - 1]
				mid.add_child(TavernView.trick(last[0], last[1], "Du", str(tav["opp"]), tt))
			elif tav["phase"] == "cards":
				var yl := Ui.label("Du spielst aus.", 8, Ui.TEXT)
				yl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				mid.add_child(yl)
			# own hand
			var hrow := HBoxContainer.new()
			hrow.alignment = BoxContainer.ALIGNMENT_CENTER
			hrow.add_theme_constant_override("separation", 3)
			for i in tav["ph"].size():
				var ci: int = i
				hrow.add_child(_card_btn(tav["ph"][i], func():
					_play_card(ci)
					_build_menu(), tav["phase"] == "cards"))
			mid.add_child(hrow)
			# earlier tricks, small
			var upto := tricks.size() if tav.has("npc_card") else tricks.size() - 1
			if upto > 0:
				var hist := HBoxContainer.new()
				hist.alignment = BoxContainer.ALIGNMENT_CENTER
				hist.add_theme_constant_override("separation", 4)
				for i in upto:
					hist.add_child(TavernView.trick(tricks[i][0], tricks[i][1], "Stich %d" % (i + 1), "", 0, true))
				mid.add_child(hist)
	if tav.has("msg"):
		var ml := Ui.label(str(tav["msg"]), 9, Color("b8f0a0"))
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mid.add_child(ml)
		if tav.get("phase", "") == "done":
			TavernView.reveal(ml, t0 if tav["game"] == "dice" else int(tav.get("trick_t", 0)), TavernView.ROLL_MS if tav["game"] == "dice" else 350)
	_tavern_pvp(body)


func _dice_start() -> void:
	tav["roll_t"] = TavernView.now()
	tav["mask_p"] = []
	tav["mask_n"] = []
	Game.play_sfx("dice", 0.05)


func _dice_reroll(reroll: bool) -> void:
	var mp := [false, false, false, false, false]
	if reroll:
		for i in 5:
			if not tav["hold"][i]:
				tav["pd"][i] = randi_range(1, 6)
				mp[i] = true
	var mn := [false, false, false, false, false]
	var keep := Tavern.npc_keep(tav["nd"])
	for i in 5:
		if not keep[i]:
			tav["nd"][i] = randi_range(1, 6)
			mn[i] = true
	tav["roll_t"] = TavernView.now()
	tav["mask_p"] = mp
	tav["mask_n"] = mn
	if mp.has(true) or mn.has(true):
		Game.play_sfx("dice", 0.05)
	_tav_settle(Tavern.compare(Tavern.score(tav["pd"]), Tavern.score(tav["nd"])))


func _npc_lead() -> void:
	tav.erase("npc_card")
	if int(tav["round"]) % 2 == 0:
		var i: int = randi() % tav["nh"].size()
		tav["npc_card"] = tav["nh"][i]
		tav["nh"].remove_at(i)
		tav["lead_t"] = TavernView.now() + (350 if int(tav["round"]) > 0 else 0)


func _play_card(i: int) -> void:
	var pc: Array = tav["ph"][i]
	tav["ph"].remove_at(i)
	var nc: Array
	if tav.has("npc_card"):
		nc = tav["npc_card"]
	else:
		var j := Tavern.npc_card(tav["nh"], pc)
		nc = tav["nh"][j]
		tav["nh"].remove_at(j)
	var r := Tavern.card_vs(pc, nc)
	if r > 0:
		tav["score"][0] += 1
	elif r < 0:
		tav["score"][1] += 1
	if not tav.has("tricks"):
		tav["tricks"] = []
	tav["tricks"].append([pc, nc])
	tav["trick_t"] = TavernView.now()
	Game.play_sfx("card", 0.05)
	tav["log"].append("%s gegen %s: %s" % [Tavern.card_name(pc), Tavern.card_name(nc), "Stich für dich" if r > 0 else ("Stich für " + str(tav["opp"]) if r < 0 else "Gleichstand")])
	tav["round"] = int(tav["round"]) + 1
	if int(tav["round"]) >= 3:
		tav.erase("npc_card")
		_tav_settle(signi(int(tav["score"][0]) - int(tav["score"][1])))
	else:
		_npc_lead()


func _tavern_pvp(body: Control) -> void:
	var col := _column(body, "Gegen Mitspieler", true, 90)
	if not Net.active or Net.peers.is_empty():
		var nl := Ui.label("Im Koop kannst du deine Mitspieler hier zu Knochenwürfeln oder Runenkarten herausfordern.", 7, Ui.TEXT_DIM)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(nl)
		return
	var inv: Dictionary = main.pvp_invite_in
	if not inv.is_empty():
		col.add_child(Ui.label("%s fordert dich heraus: %s um %d Gold" % [Net.peer_name(int(inv["peer"])), "Knochenwürfel" if inv["g"] == "dice" else "Runenkarten", int(inv["stake"])], 8, Ui.GOLD))
		col.add_child(_button("Annehmen", func():
			main.pvp_answer(true)
			_build_menu()))
		col.add_child(_button("Ablehnen", func():
			main.pvp_answer(false)
			_build_menu()))
		return
	var pv: Dictionary = main.pvp
	if pv.is_empty() or pv["state"] == "done":
		if not pv.is_empty():
			var r: int = pv["result"]
			col.add_child(Ui.label(("Gewonnen! +%d Gold" if r > 0 else ("Verloren. −%d Gold" if r < 0 else "Unentschieden.")) % int(pv["stake"]) if r != 0 else "Unentschieden.", 9, Ui.GOLD))
			if pv["g"] == "dice":
				col.add_child(Ui.label("Du: " + Tavern.rank_name(pv["mine"][0]), 8, Ui.TEXT))
				col.add_child(TavernView.dice_row(pv["mine"][0], false, int(pv.get("roll_t", 0)), []))
				col.add_child(Ui.label("Gegner: " + Tavern.rank_name(pv["theirs"][0]), 8, Ui.TEXT))
				col.add_child(TavernView.dice_row(pv["theirs"][0], true, int(pv.get("roll_t", 0)), []))
		for pid in Net.peers:
			var p: int = pid
			col.add_child(Ui.label(Net.peer_name(p), 8, Ui.TEXT))
			var row := HBoxContainer.new()
			var b1 := _button("Würfeln", func():
				main.pvp_invite(p, "dice", int(tav["stake"]))
				_build_menu())
			b1.add_theme_font_size_override("font_size", 8)
			row.add_child(b1)
			var b2 := _button("Karten", func():
				main.pvp_invite(p, "cards", int(tav["stake"]))
				_build_menu())
			b2.add_theme_font_size_override("font_size", 8)
			row.add_child(b2)
			col.add_child(row)
		col.add_child(Ui.label("Einsatz: %d Gold (links wählen)" % int(tav["stake"]), 7, Ui.TEXT_DIM))
		return
	if pv["state"] == "wait":
		col.add_child(Ui.label("Warte auf %s …" % Net.peer_name(int(pv["peer"])), 8, Ui.TEXT_DIM))
		return
	if pv["g"] == "dice":
		col.add_child(Ui.label("Würfel rollen …", 8, Ui.TEXT_DIM))
		return
	col.add_child(Ui.label("Runenkarten um %d Gold · Stich %d/3" % [int(pv["stake"]), mini(3, pv["mine"].size() + 1)], 8, Ui.GOLD))
	for r2 in 3:
		if pv["mine"].has(r2) and pv["theirs"].has(r2):
			col.add_child(TavernView.trick(pv["mine"][r2], pv["theirs"][r2], "Stich %d" % (r2 + 1), "", 0, true))
	var hand: Array = main.pvp_hand()
	var used: Array = pv["mine"].values()
	var waiting: bool = pv["mine"].size() > pv["theirs"].size()
	var hrow := HBoxContainer.new()
	for i in hand.size():
		var ci: int = i
		hrow.add_child(_card_btn(hand[i], func():
			main.pvp_play_card(ci)
			_build_menu(), not used.has(hand[i]) and not waiting))
	col.add_child(hrow)
	if waiting:
		col.add_child(Ui.label("Warte auf die Karte deines Gegners …", 7, Ui.TEXT_DIM))


func _tab_stash(body: Control) -> void:
	if main.map_name != Home.NAME:
		body.add_child(Ui.label("Die Truhe steht in deinem Haus in Hollerbrunn.", 9, Ui.TEXT_DIM))
		return
	var left := _column(body, "Rucksack")
	var shown := 0
	var keys: Array = Game.inv.keys()
	keys.sort()
	for k in keys:
		var ks := str(k)
		if Home.KEEP_OUT.has(ks) or int(Game.inv[k]) <= 0:
			continue
		var row := _item_row(ks, int(Game.inv[k]))
		var b := _button("Einlagern", func():
			Home.store(ks, int(Game.inv.get(ks, 0)))
			Game.play_sfx("select", 0.0)
			_build_menu())
		b.add_theme_font_size_override("font_size", 8)
		row.add_child(b)
		left.add_child(row)
		shown += 1
	if shown == 0:
		left.add_child(Ui.label("Nichts zum Einlagern.", 8, Ui.TEXT_DIM))
	var right := _column(body, "Truhe")
	var st := Home.stash()
	var sk: Array = st.keys()
	sk.sort()
	for k in sk:
		var ks2 := str(k)
		var row2 := _item_row(ks2, int(st[k]))
		var b2 := _button("Nehmen", func():
			Home.take(ks2, int(Home.stash().get(ks2, 0)))
			Game.play_sfx("select", 0.0)
			_build_menu())
		b2.add_theme_font_size_override("font_size", 8)
		row2.add_child(b2)
		right.add_child(row2)
	if sk.is_empty():
		right.add_child(Ui.label("Die Truhe ist leer. Hier ist alles sicher aufbewahrt.", 8, Ui.TEXT_DIM))


func _item_row(id: String, n := 0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var sl := Ui.Slot.new(id, "", n, 20.0)
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var nm := Items.item_name(id) if id != "pfeile" else "10 Pfeile"
	var l := Ui.label(nm, 9, Items.rarity_color(id) if Items.is_gear(id) else Ui.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(l)
	var d := Items.describe(id)
	if d != "":
		var dl := Ui.label(d, 7, Ui.TEXT_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(dl)
	return row


func _tab_craft(body: Control) -> void:
	var col := _column(body, Game.STATION_NAMES[menu_station] if menu_station != "" else "Unterwegs herstellen")
	var hint_txt := "Pfeile, kleine Heiltränke und Fackeln gehen überall. Schmieden nur am Amboss, Tränke am Braufass, Schnitzen und Schriftrollen an der Werkbank (in jeder Stadt)."
	var hint := Ui.label(hint_txt, 8, Color("ffb080"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(hint)
	for r in Game.recipes:
		if r["station"] != "" and r["station"] != menu_station:
			continue
		# only show what the player can almost make (keeps the list short)
		var rsk: float = Game.skills[r["skill"]]
		if float(r.get("min", 0.0)) > rsk + 15.0:
			continue
		if r.has("tier") and float(r["min"]) + 25.0 < rsk:
			continue
		var cost_txt := ""
		for c in r["cost"]:
			cost_txt += "%d %s, " % [r["cost"][c], Items.item_name(c)]
		var rid: String = r["id"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		# how often the recipe can be made with what is in the bag
		var can_n := 999
		for c in r["cost"]:
			can_n = mini(can_n, int(Game.inv.get(c, 0)) / maxi(1, int(r["cost"][c])))
		if r["cost"].is_empty():
			can_n = 0
		var sl := Ui.Slot.new(rid, "", can_n, 20.0)
		sl.show_one = true
		sl.selected = craft_sel == rid
		sl.pressed.connect(func():
			craft_sel = rid
			Game.play_sfx("select", 0.0)
			_build_menu())
		row.add_child(sl)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var ok := Game.has_cost(r["cost"])
		v.add_child(Ui.label(r["name"], 9, Items.rarity_color(rid) if Items.is_gear(rid) else Ui.TEXT))
		var info := "%s  ·  %s%s" % [cost_txt.trim_suffix(", "), Game.SKILL_NAMES[r["skill"]], (" ab %d" % roundi(r["min"])) if r.has("min") else ""]
		v.add_child(Ui.label(info, 7, Ui.TEXT_DIM if ok else Color(0.75, 0.5, 0.45)))
		var btn := _button("Herstellen", func():
			menu_msg = Game.craft(rid)
			Game.play_sfx("craft", 0.05)
			_build_menu())
		btn.disabled = not ok
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(btn)
		col.add_child(row)
	# details of the selected recipe: stat range + comparison with the equipped item
	var det := _card(body, "Vorschau", 150, false)
	if craft_sel == "" or not Items.is_gear(craft_sel):
		var hl := Ui.label("Tippe auf ein Symbol, um die Werte zu sehen und mit deiner Ausrüstung zu vergleichen.", 8, Ui.TEXT_DIM)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD
		hl.custom_minimum_size = Vector2(112, 0)
		det.add_child(hl)
		return
	var nl := Ui.label(Items.item_name(craft_sel), 10, Items.rarity_color(craft_sel))
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD
	nl.custom_minimum_size = Vector2(112, 0)
	det.add_child(nl)
	var rng := Items.craft_range(craft_sel)
	var rnames := {"atk": "Angriff", "bow": "Bogen", "spell": "Magie", "def": "Rüstung", "hp": "Leben", "mana": "Mana"}
	for k in rng:
		det.add_child(Ui.label("%s %d–%d" % [rnames[k], rng[k][0], rng[k][1]], 9, Ui.GOLD))
	det.add_child(Ui.label("Durchschnitt im Vergleich:", 7, Ui.TEXT_DIM))
	_compare_rows(det, Items._with_q(craft_sel, 50))


func _tab_shop(body: Control) -> void:
	var left := _column(body, menu_shop_name + " verkauft")
	for id in Items.shop_stock(menu_shop, int(Game.flags.get("regions_open", 1))):
		var iid: String = id
		var p := Game.buy_price(id)
		var row := _item_row(iid)
		var b := _button("%d G" % p, func():
			menu_msg = Game.buy(iid)
			Game.play_sfx("pickup", 0.0)
			_build_menu())
		b.custom_minimum_size = Vector2(46, 0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = int(Game.inv["gold"]) < p or (iid == "zuegel" and int(Game.inv.get("zuegel", 0)) > 0)
		row.add_child(b)
		left.add_child(row)
	var right := _column(body, "Verkaufen")
	var items := Game.sellables()
	if items.is_empty():
		right.add_child(Ui.label("Du hast nichts zu verkaufen.", 8, Ui.TEXT_DIM))
	for id in items:
		var sid: String = id
		var g := Game.sell_price(id)
		var row2 := _item_row(sid, int(Game.inv[sid]))
		var b2 := _button("+%d G" % g, func():
			menu_msg = Game.sell(sid)
			Game.play_sfx("pickup", 0.0)
			_build_menu())
		b2.custom_minimum_size = Vector2(46, 0)
		b2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row2.add_child(b2)
		right.add_child(row2)


func _button(text_: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text_
	b.focus_mode = Control.FOCUS_ALL if Game.pad else Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _label(s: String, size: int, c: Color) -> Label:
	return Ui.label(s, size, c)


# ------------------------------------------------------------------ v2.2 farm (Bäuerin Greta)
func _farm_msg(t: String) -> void:
	menu_msg = t
	Game.save_game()
	_build_menu()


func _tab_farm(body: Control) -> void:
	var d := Farm.data()
	var left := _column(body, "Hof · " + Farm.status_line(), true, 150)
	left.add_child(Ui.label("Felder", 8, Ui.GOLD))
	for i in Farm.PLOTS.size():
		var ci: int = i
		var row := HBoxContainer.new()
		var owned := Farm.plot_owned(i)
		var nm := Ui.label("Feld %d%s" % [i + 1, " · deins" if owned else ""], 8, Ui.TEXT if owned else Ui.TEXT_DIM)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		if not owned:
			var b := _button("Kaufen · %d Gold" % Farm.PLOT_PRICE[i], func(): _farm_msg(Farm.buy_plot(ci)))
			b.add_theme_font_size_override("font_size", 7)
			b.disabled = i > 0 and not Farm.plot_owned(i - 1)
			row.add_child(b)
		left.add_child(row)
	left.add_child(Ui.label("Gebäude", 8, Ui.GOLD))
	for bk in Farm.BUILDINGS:
		var bkey: String = bk
		var bd: Dictionary = Farm.BUILDINGS[bk]
		var row2 := HBoxContainer.new()
		var nm2 := Ui.label(str(bd["name"]), 8, Ui.TEXT if Farm.built(bk) else Ui.TEXT_DIM)
		nm2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm2.tooltip_text = str(bd["info"])
		row2.add_child(nm2)
		if Farm.built(bk):
			row2.add_child(Ui.label("steht", 7, Color("a0e0a0")))
		else:
			var b2 := _button("Bauen · %d Gold" % int(bd["price"]), func():
				_farm_msg(Farm.build(main, bkey)))
			b2.add_theme_font_size_override("font_size", 7)
			row2.add_child(b2)
		left.add_child(row2)
		var il := Ui.label(str(bd["info"]), 6, Ui.TEXT_DIM)
		il.autowrap_mode = TextServer.AUTOWRAP_WORD
		left.add_child(il)
	# seeds
	var mid := _column(body, "Saatgut", true, 150)
	var tip := Ui.label("Tipp: Säen nimmt die markierte Saat. Gießen jeden Tag, Regen gießt mit. Falsche Jahreszeit = die Pflanze verdorrt.", 6, Ui.TEXT_DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD
	mid.add_child(tip)
	for crop in Farm.CROPS:
		var ck: String = crop
		var sk := Farm.seed_of(ck)
		var cd: Array = Farm.CROPS[ck]
		var avail := (cd[1] as Array).has(Farm.season()) or (ck == "mondblume" and Farm.built("glashaus")) or (Farm.built("glashaus") and not (cd[1] as Array).is_empty())
		var row3 := HBoxContainer.new()
		var sel := str(d.get("seed", "")) == sk
		var nb := _button(("● " if sel else "") + "%s (%d)" % [Items.item_name(ck), int(Game.inv.get(sk, 0))], func():
			Farm.data()["seed"] = sk
			_build_menu())
		nb.add_theme_font_size_override("font_size", 7)
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nb.tooltip_text = "%d Tage · %s · Verkauf %d Gold%s" % [int(cd[0]), Farm.season_text(ck), Items.price(ck), (" · wächst nach" if int(cd[2]) > 0 else "")]
		row3.add_child(nb)
		var bb := _button("5× %d" % (Items.price(sk) * 5), func():
			if int(Game.inv["gold"]) < Items.price(sk) * 5:
				_farm_msg("Nicht genug Gold.")
				return
			Game.inv["gold"] -= Items.price(sk) * 5
			Game.add_item(sk, 5, false)
			Farm.data()["seed"] = sk
			_farm_msg("5× %s gekauft." % Items.item_name(sk)))
		bb.add_theme_font_size_override("font_size", 7)
		bb.disabled = not avail
		row3.add_child(bb)
		mid.add_child(row3)
		mid.add_child(Ui.label("   %d Tage · %s" % [int(cd[0]), Farm.season_text(ck)], 6, Ui.TEXT_DIM if avail else Color(0.55, 0.45, 0.4)))
	# animals + selling
	var right := _column(body, "Tiere & Verkauf", true, 130)
	for ak in Farm.ANIMALS:
		var akey: String = ak
		var ad: Array = Farm.ANIMALS[ak]
		var b3 := _button("%s kaufen · %d" % [ad[0], int(ad[1])], func():
			_farm_msg(Farm.buy_animal(akey))
			main.refresh_farm_animals())
		b3.add_theme_font_size_override("font_size", 7)
		b3.disabled = not Farm.built(str(ad[3]))
		right.add_child(b3)
	var arr: Array = d["animals"]
	if not arr.is_empty():
		for a in arr:
			var st := "fertig ✓" if a.get("ready", false) else ("satt" if a.get("fed", false) else "hungrig")
			right.add_child(Ui.label("%s (%s) %s · %s" % [a["n"], Farm.ANIMALS[str(a["k"])][0], Farm.hearts(a), st], 6, Ui.TEXT))
	var fb := _button("10× Tierfutter · 60 Gold", func():
		if int(Game.inv["gold"]) < 60:
			_farm_msg("Nicht genug Gold.")
			return
		Game.inv["gold"] -= 60
		Game.add_item("futter", 10, false)
		_farm_msg("10× Tierfutter gekauft (du hast %d)." % int(Game.inv["futter"])))
	fb.add_theme_font_size_override("font_size", 7)
	right.add_child(fb)
	right.add_child(Ui.label("Futter: %d" % int(Game.inv.get("futter", 0)), 7, Ui.TEXT_DIM))
	var sb := _button("Ernte & Tierwaren verkaufen", func(): _farm_msg(Farm.sell_produce()))
	sb.add_theme_font_size_override("font_size", 7)
	right.add_child(sb)
	var tl := Ui.label("Greta zahlt den vollen Preis. Am Lagerfeuer kochst du aus Ernte, Eiern und Milch starke Mahlzeiten.", 6, Ui.TEXT_DIM)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(tl)


# ------------------------------------------------------------------ v2.2 house design
var deco_tile := Vector2i(-1, -1)
var deco_rot := 0
var deco_wood := 0


func _wood_row(parent: Control, cur: int, cb: Callable) -> void:
	parent.add_child(Ui.label("Holz", 8, Ui.GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	for i in Deco.WOODS.size():
		var wi: int = i
		var wb := _button(("● " if cur == i else "") + str(Deco.WOODS[i][0]), func(): cb.call(wi))
		wb.add_theme_font_size_override("font_size", 7)
		var tc: Color = Color(0.78, 0.55, 0.35) * (Deco.WOODS[i][1] as Color)
		wb.add_theme_color_override("font_color", tc.lightened(0.25))
		grid.add_child(wb)
	parent.add_child(grid)


func _deco_msg(t: String) -> void:
	menu_msg = t
	Game.save_game()
	_build_menu()


func _tab_deco(body: Control) -> void:
	var t := deco_tile
	var e := Deco.at(t)
	var left := _column(body, "Platz", true, 170)
	if not e.is_empty():
		var nm := Deco.name(Deco.item(str(e["k"])))
		left.add_child(Ui.label(nm, 9, Ui.GOLD))
		left.add_child(_button("Drehen ⟳", func():
			Deco.rotate(main, t)
			Game.save_game()
			_build_menu()))
		if Deco.LIST[str(e["k"])][1] != "rug":
			_wood_row(left, int(e.get("w", 0)), func(w: int):
				Deco.set_wood(main, t, w)
				Game.save_game()
				_build_menu())
		left.add_child(_button("Einlagern (zurück ins Inventar)", func():
			_deco_msg(Deco.store(main, t))))
		var hint := Ui.label("Zum Verschieben: einlagern und an anderer Stelle neu aufstellen.", 7, Ui.TEXT_DIM)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD
		left.add_child(hint)
	else:
		var rr := HBoxContainer.new()
		rr.add_child(Ui.label("Ausrichtung: %s" % ["Süden", "Osten", "Norden", "Westen"][deco_rot], 8, Ui.TEXT))
		rr.add_child(_button("⟳", func():
			deco_rot = (deco_rot + 1) % 4
			_build_menu()))
		left.add_child(rr)
		_wood_row(left, deco_wood, func(w: int):
			deco_wood = w
			_build_menu())
		var any := false
		for k in Deco.LIST:
			var id := Deco.item(k)
			var n := int(Game.inv.get(id, 0))
			if n <= 0:
				continue
			any = true
			var kk: String = k
			var b := _button("%s (%d) aufstellen" % [Deco.name(id), n], func():
				_deco_msg(Deco.place(main, t, kk, deco_rot, deco_wood)))
			b.add_theme_font_size_override("font_size", 7)
			left.add_child(b)
		if not any:
			var nl := Ui.label("Du hast keine Möbel dabei. Zimmermann Anselm in Hollerbrunn verkauft welche, einfache baust du an der Werkbank, und seltene Stücke findest du in Truhen und bei Bossen.", 7, Ui.TEXT_DIM)
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD
			left.add_child(nl)
	var right := _column(body, "Raum gestalten", true, 150)
	right.add_child(Ui.label("Boden", 8, Ui.GOLD))
	var cur_f := str(Game.flags.get("home_floor", "holz"))
	for f in Deco.FLOORS:
		var fk: String = f[0]
		var fb := _button(("● " if cur_f == fk else "") + str(f[1]), func():
			Game.flags["home_floor"] = fk
			main.view.on_map_loaded()
			_deco_msg("Neuer Boden: %s." % str(f[1])))
		fb.add_theme_font_size_override("font_size", 7)
		right.add_child(fb)
	right.add_child(Ui.label("Wandfarbe", 8, Ui.GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	for i in Deco.WALLS.size():
		var wi: int = i
		var wb := _button(("● " if int(Game.flags.get("home_wall", 0)) == i else "") + str(Deco.WALLS[i][0]), func():
			Game.flags["home_wall"] = wi
			main.view.on_map_loaded()
			_deco_msg("Neue Wandfarbe: %s." % str(Deco.WALLS[wi][0])))
		wb.add_theme_font_size_override("font_size", 7)
		wb.add_theme_color_override("font_color", (Deco.WALLS[i][1] as Color).lightened(0.4))
		grid.add_child(wb)
	right.add_child(grid)
	var tip := Ui.label("Teppiche nebeneinander verschmelzen zu einem großen Teppich.", 7, Ui.TEXT_DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(tip)


func _tab_carpenter(body: Control) -> void:
	var left := _column(body, "Möbel von Anselm", true, 200)
	for k in Deco.LIST:
		var d: Array = Deco.LIST[k]
		if d[4] != "shop":
			continue
		var kk: String = k
		var row := HBoxContainer.new()
		var have := int(Game.inv.get(Deco.item(k), 0))
		var nm := Ui.label("%s%s" % [d[0], (" (%d)" % have) if have > 0 else ""], 8, Ui.TEXT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var b := _button("%d Gold" % int(d[3]), func(): _deco_msg(Deco.buy(kk)))
		b.add_theme_font_size_override("font_size", 7)
		row.add_child(b)
		left.add_child(row)
	var right := _column(body, "Werkbank & Beute", true, 120)
	var t1 := Ui.label("An jeder Werkbank baust du selbst:", 7, Ui.TEXT_DIM)
	t1.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(t1)
	for k in Deco.CRAFT:
		var cost: Dictionary = Deco.CRAFT[k]
		var parts := []
		for c in cost:
			parts.append("%d %s" % [cost[c], Items.item_name(c)])
		right.add_child(Ui.label("%s: %s" % [Deco.LIST[k][0], ", ".join(parts)], 7, Ui.TEXT))
	var t2 := Ui.label("Seltene Stücke wie die Goldene Waffenwand, die Prunksäule oder der Goldene Prunkteppich liegen manchmal in Gewölbetruhen oder fallen bei Bossen.", 7, Ui.TEXT_DIM)
	t2.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(t2)
	var t3 := Ui.label("Aufstellen: In deinem Haus vor einen freien Platz stellen und Aktion drücken.", 7, Color("c8e0a8"))
	t3.autowrap_mode = TextServer.AUTOWRAP_WORD
	right.add_child(t3)
