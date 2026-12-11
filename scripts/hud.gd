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
var menu_msg := ""
var confirm_new := false


func _ready() -> void:
	font = ThemeDB.fallback_font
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
		{"id": "potion", "label": "Trank", "pos": Vector2(W - 54, 20), "r": 13.0, "col": Color("a03048")},
		{"id": "menu", "label": "Menü", "pos": Vector2(W - 22, 20), "r": 13.0, "col": Color("4a4a5a")},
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
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.physical_keycode)
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if title:
				title = false
				get_tree().paused = false
				Game.play_sfx("select", 0.0)
				return
			if dialog_active():
				_advance_dialog()
				return
			if menu != null:
				return
			for b in buttons:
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


func _on_key(k: int) -> void:
	if title:
		title = false
		get_tree().paused = false
		return
	if dialog_active():
		if k in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_J]:
			_advance_dialog()
		return
	if menu != null:
		if k in [KEY_TAB, KEY_M, KEY_ESCAPE]:
			close_menu()
		return
	match k:
		KEY_J, KEY_SPACE:
			_press("attack")
		KEY_K:
			_press("shoot")
		KEY_L:
			_press("cast")
		KEY_E:
			_press("interact")
		KEY_Q:
			_press("potion")
		KEY_TAB, KEY_M, KEY_ESCAPE:
			_press("menu")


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
		"menu":
			open_menu("char")


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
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
	var y := 50.0 if (main and main.boss != null and is_instance_valid(main.boss) and main.boss.active) else 48.0
	for tt in toasts:
		var a := clampf(3.2 - tt["t"], 0.0, 1.0)
		var c: Color = tt["c"]
		c.a = a
		_text_c(tt["s"], Vector2(s.x / 2.0, y), 9, c)
		y += 11.0
	if banner_t > 0.0:
		var a2 := clampf(banner_t, 0.0, 1.0)
		_text_c(banner_text, Vector2(s.x / 2.0, s.y * 0.32), 18, Color(1, 0.92, 0.7, a2))
	if main and main.boss != null and is_instance_valid(main.boss) and main.boss.active:
		var b = main.boss
		var bw := 200.0
		var bx := (s.x - bw) / 2.0
		draw_rect(Rect2(bx - 1, 31, bw + 2, 7), Color("1a1424"))
		draw_rect(Rect2(bx, 32, bw * maxf(0.0, b.hp / b.max_hp), 5), Color("a03ad0"))
		_text_c(b.display_name, Vector2(s.x / 2.0, 28), 8, Color("e8d0ff"))
	if dialog_active():
		_draw_dialog(s)


func _bar(r: Rect2, frac: float, col: Color) -> void:
	draw_rect(r.grow(1.5), Color(0.05, 0.03, 0.1, 0.75))
	draw_rect(r, Color(0.15, 0.12, 0.22, 0.9))
	var f := Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y))
	draw_rect(f, col)
	draw_rect(Rect2(f.position, Vector2(f.size.x, r.size.y * 0.4)), col.lightened(0.35))
	draw_rect(Rect2(f.position + Vector2(0, r.size.y * 0.75), Vector2(f.size.x, r.size.y * 0.25)), col.darkened(0.3))


func _draw_bars() -> void:
	var mh := Game.max_hp()
	var mm := Game.max_mana()
	draw_rect(Rect2(3, 3, 156, 48), Color(0.04, 0.03, 0.08, 0.35))
	_heart(Vector2(10, 11), Color("e04848"))
	_bar(Rect2(18, 7, 84, 8), Game.hp / mh, Color("d03838"))
	_text("%d/%d" % [ceili(Game.hp), ceili(mh)], Vector2(106, 15), 8, Color.WHITE)
	draw_circle(Vector2(10, 22), 3.0, Color("4a80f0"))
	draw_circle(Vector2(9, 21), 1.0, Color("c0d8ff"))
	_bar(Rect2(18, 19, 84, 5), Game.mana / mm, Color("3a70e0"))
	_text("%d" % floori(Game.mana), Vector2(106, 25), 7, Color("b0c8ff"))
	_text("Pfeile %d   Tränke %d   Gold %d" % [Game.inv["pfeile"], Game.inv["trank"], Game.inv["gold"]], Vector2(7, 37), 8, Color("f0e0c0"))
	var extra := []
	if Game.inv["schluessel"] > 0:
		extra.append("Schlüssel %d" % Game.inv["schluessel"])
	if Game.flags.get("moorstiefel", false):
		extra.append("Moorstiefel")
	if not extra.is_empty():
		_text("   ".join(extra), Vector2(7, 47), 8, Color("ffe060"))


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
		var pressed: bool = b["id"] in held.values()
		var c: Color = b["col"]
		var r: float = b["r"] * (0.92 if pressed else 1.0)
		var p: Vector2 = b["pos"]
		draw_circle(p + Vector2(0, 1.5), r, Color(0, 0, 0, 0.3))
		draw_circle(p, r, Color(c.r, c.g, c.b, 0.8 if pressed else 0.55))
		draw_circle(p + Vector2(0, -r * 0.25), r * 0.7, Color(1, 1, 1, 0.08))
		draw_arc(p, r, 0, TAU, 40, Color(1, 1, 1, 0.55), 1.2, true)
		_icon(b["id"], p + Vector2(0, -2 if r > 15.0 else 0), r * 0.5)
		if r > 15.0:
			_text_c(b["label"], p + Vector2(0, r * 0.72), 6, Color(1, 1, 1, 0.85))
	if Game.flags.get("feuerball", false):
		var mb = buttons[2]
		_text_c("%d" % ceili(Game.spell_cost()), mb["pos"] + Vector2(mb["r"] * 0.75, -mb["r"] * 0.6), 6, Color("b0c8ff"))


func _icon(id: String, p: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.95)
	match id:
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
	var r := Rect2(16, s.y - 82, s.x - 32, 74)
	draw_rect(r.grow(4), Color(0, 0, 0, 0.35))
	draw_rect(r.grow(1), Color("c8a868"))
	draw_rect(r, Color(0.08, 0.06, 0.14, 0.95))
	var y := r.position.y + 14
	if dialog_name != "":
		_text(dialog_name, Vector2(r.position.x + 8, y), 9, Color("ffd860"))
		y += 13
	draw_multiline_string(font, Vector2(r.position.x + 8, y), dialog_lines[dialog_i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 22, 9, 4, Color.WHITE)
	if int(t * 3.0) % 2 == 0:
		var p := r.end - Vector2(12, 8)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, 0), p + Vector2(3, 4)]), Color("ffd860"))


func _draw_title(s: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.04, 0.1, 0.82))
	_text_c("VALDRITH", Vector2(s.x / 2.0, s.y * 0.36), 40, Color("e8c040"))
	_text_c("Die Splitterkrone", Vector2(s.x / 2.0, s.y * 0.36 + 22), 14, Color("e8e0c8"))
	var a := 0.5 + 0.5 * sin(t * 4.0)
	_text_c("Tippe, um zu beginnen", Vector2(s.x / 2.0, s.y * 0.66), 11, Color(1, 1, 1, a))
	_text_c("Links: bewegen   ·   Rechts: Schwert, Bogen, Magie, Aktion", Vector2(s.x / 2.0, s.y * 0.82), 8, Color(0.8, 0.8, 0.9))
	_text_c("Alles, was du tust, verbessert deine Fähigkeiten.", Vector2(s.x / 2.0, s.y * 0.82 + 12), 8, Color(0.8, 0.8, 0.9))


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


func open_menu(tab := "char", shop := "", shop_name := "") -> void:
	menu_tab = tab
	menu_shop = shop
	menu_shop_name = shop_name
	menu_at_bench = tab == "craft"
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


func _build_menu() -> void:
	if menu:
		menu.queue_free()
	var s := get_viewport_rect().size
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.12, 0.94)
	sb.border_color = Color("c8a868")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 6
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(14, 8)
	panel.size = Vector2(s.x - 28, s.y - 16)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	menu = panel
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	panel.add_child(root)
	# tab bar
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	root.add_child(tabs)
	var tab_list := [["char", "Charakter"], ["gear", "Ausrüstung"], ["craft", "Herstellen"], ["map", "Karte"]]
	if menu_shop != "":
		tab_list.append(["shop", "Handel"])
	if menu_at_stone:
		tab_list.append(["travel", "Reisen"])
	for tdef in tab_list:
		var tb := _button(tdef[1], func():
			menu_tab = tdef[0]
			menu_msg = ""
			_build_menu())
		if menu_tab == tdef[0]:
			tb.add_theme_color_override("font_color", Color("ffd860"))
			tb.add_theme_color_override("font_hover_color", Color("ffd860"))
		tabs.add_child(tb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp)
	tabs.add_child(_label("Gold: %d" % Game.inv["gold"], 9, Color("ffd860")))
	var close := _button("  Weiter  ", close_menu)
	tabs.add_child(close)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	match menu_tab:
		"char":
			_tab_char(body)
		"gear":
			_tab_gear(body)
		"craft":
			_tab_craft(body)
		"shop":
			_tab_shop(body)
		"map":
			_tab_map(body)
		"travel":
			_tab_travel(body)
	if menu_msg != "":
		root.add_child(_label(menu_msg, 9, Color("a0ffa0")))


func _column(parent: Control, title_text: String, scroll := true) -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(outer)
	outer.add_child(_label(title_text, 11, Color("ffd860")))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scroll:
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.mouse_filter = Control.MOUSE_FILTER_PASS
		outer.add_child(sc)
		sc.add_child(col)
	else:
		outer.add_child(col)
	return col


func _tab_char(body: Control) -> void:
	var left := _column(body, "Fähigkeiten")
	for k in Game.SKILL_ORDER:
		var row := HBoxContainer.new()
		var l := _label(Game.SKILL_NAMES[k], 9, Color.WHITE)
		l.custom_minimum_size = Vector2(92, 0)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(60, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = 100.0
		bar.value = Game.skills[k]
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("e8c040")
		fill.set_corner_radius_all(3)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("2a2440")
		bg.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", bg)
		row.add_child(bar)
		row.add_child(_label(" %.1f" % Game.skills[k], 9, Color("ffe080")))
		left.add_child(row)
	var right := _column(body, "Werte")
	for line in [
		"Lebenspunkte: %d" % roundi(Game.max_hp()),
		"Mana: %d" % roundi(Game.max_mana()),
		"Schwertschaden: %.1f" % Game.sword_damage(),
		"Bogenschaden: %.1f" % Game.bow_damage(),
		"Rüstung: %d  (-%d%% Schaden)" % [roundi(Game.defense()), roundi(minf(0.6, Game.defense() * 0.03) * 100.0)],
		"Blockchance: %d%%" % roundi(Game.block_chance() * 100.0),
		"Heiltrank heilt: %d" % roundi(Game.potion_heal()),
		("Feuerball: %.1f Schaden, %.1f Mana" % [Game.spell_damage(), Game.spell_cost()]) if Game.flags.get("feuerball", false) else "Feuerball: noch nicht erlernt",
		"Kronensplitter: %d / 5" % Game.inv.get("splitter", 0)]:
		right.add_child(_label(line, 9, Color("d0d0e0")))
	var inv_text := ""
	for k in ["holz", "erz", "felle", "kraeuter", "pilze", "pfeile", "trank", "schluessel"]:
		if int(Game.inv.get(k, 0)) > 0:
			inv_text += "%s: %d   " % [Items.item_name(k), Game.inv[k]]
	right.add_child(_label("Beutel", 11, Color("ffd860")))
	var il := _label(inv_text if inv_text != "" else "leer", 8, Color.WHITE)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD
	il.custom_minimum_size = Vector2(150, 0)
	right.add_child(il)
	var newb := _button("Wirklich neu starten?" if confirm_new else "Neues Spiel", func():
		if confirm_new:
			Game.new_game()
			close_menu()
			main.load_map("world", "start")
		else:
			confirm_new = true
			_build_menu())
	right.add_child(newb)


func _tab_map(body: Control) -> void:
	var tex: Texture2D = main.map_texture()
	var holder := Control.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(holder)
	var side := 210.0
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.size = Vector2(side, side)
	holder.add_child(tr)
	var info := _column(body, "Valdrith", false)
	info.custom_minimum_size = Vector2(170, 0)
	var known := 0
	for town in main.wdata["towns"]:
		var nm: String = town["name"]
		var seen: bool = Game.flags.get("town_" + nm, false) or nm == "Hollerbrunn"
		if seen:
			known += 1
		info.add_child(_label(("● " if seen else "○ ") + (nm if seen else "???"), 9, Color("a0e0ff") if seen else Color(0.5, 0.5, 0.6)))
	var dg := 0
	for key in main.wdata["entrances"]:
		if Game.flags.get("found_" + key, false):
			dg += 1
	info.add_child(_label("Dungeons entdeckt: %d / %d" % [dg, main.wdata["entrances"].size()], 9, Color("ffb080")))
	info.add_child(_label("Kronensplitter: %d / 5" % Game.inv.get("splitter", 0), 9, Color("ffd860")))
	var hint := _label("Weiß = du, Blau = Städte, Orange = Dungeons. Unerforschtes Land bleibt dunkel.", 8, Color("c0c0d0"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.add_child(hint)


func _tab_travel(body: Control) -> void:
	var col := _column(body, "Wegstein: Reise zu einem bekannten Ort")
	for town in main.wdata["towns"]:
		var nm: String = town["name"]
		if not (Game.flags.get("town_" + nm, false) or nm == "Hollerbrunn"):
			continue
		var tn := nm
		col.add_child(_button("Reise nach " + nm, func():
			close_menu()
			main.travel_to(tn)))
	var l := _label("Neue Orte schaltest du frei, indem du sie zu Fuß erreichst.", 8, Color("c0c0d0"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(l)


func _tab_gear(body: Control) -> void:
	var left := _column(body, "Angelegt")
	for slot in Items.SLOTS:
		var row := HBoxContainer.new()
		var l := _label(Items.SLOT_NAMES[slot] + ":", 9, Color("c0c0d0"))
		l.custom_minimum_size = Vector2(48, 0)
		row.add_child(l)
		if Game.equip.has(slot):
			var id: String = Game.equip[slot]
			var txt := Items.item_name(id)
			var desc := Items.describe(id)
			if desc != "":
				txt += "  (" + desc + ")"
			var el := _label(txt, 8, Items.rarity_color(id))
			el.autowrap_mode = TextServer.AUTOWRAP_WORD
			el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(el)
			if slot != "waffe" and slot != "bogen":
				var sl: String = slot
				row.add_child(_button("Ablegen", func():
					Game.unequip(sl)
					_build_menu()))
		else:
			row.add_child(_label("-", 9, Color(0.6, 0.6, 0.6)))
		left.add_child(row)
	if Game.weapon_bonus > 0:
		left.add_child(_label("Klinge geschärft: +%d" % Game.weapon_bonus, 8, Color("c0c0d0")))
	var right := _column(body, "Im Gepäck")
	var any := false
	for k in Game.inv:
		if Items.is_gear(k) and int(Game.inv[k]) > 0:
			any = true
			var row := HBoxContainer.new()
			var id2: String = k
			row.add_child(_button("Anlegen", func():
				Game.equip_item(id2)
				Game.play_sfx("select", 0.0)
				_build_menu()))
			var cnt := " x%d" % Game.inv[k] if int(Game.inv[k]) > 1 else ""
			var cur: String = str(Game.equip.get(Items.def(k)["slot"], ""))
			var gl := _label("%s%s  [%s]  (%s)" % [Items.item_name(k), cnt, Items.SLOT_NAMES[Items.def(k)["slot"]], Items.describe(k)], 8, Items.rarity_color(k))
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD
			gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gl.tooltip_text = "Angelegt: " + (Items.item_name(cur) + " (" + Items.describe(cur) + ")" if cur != "" else "nichts")
			row.add_child(gl)
			right.add_child(row)
	if not any:
		var l2 := _label("Keine weitere Ausrüstung. Monster lassen manchmal etwas fallen, Händler verkaufen sie und an der Werkbank kannst du sie herstellen.", 8, Color("c0c0d0"))
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(l2)


func _tab_craft(body: Control) -> void:
	var col := _column(body, "Werkbank" if menu_at_bench else "Herstellen")
	if not menu_at_bench:
		var hint := _label("Stell dich an die Werkbank in Hollerbrunn (beim Schmied) und drücke Aktion.", 8, Color("ffb080"))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(hint)
	for r in Game.RECIPES:
		var cost_txt := ""
		for c in r["cost"]:
			cost_txt += "%d %s, " % [r["cost"][c], Items.item_name(c)]
		var row := HBoxContainer.new()
		var rid: String = r["id"]
		var btn := _button(r["name"], func():
			menu_msg = Game.craft(rid)
			Game.play_sfx("craft", 0.05)
			_build_menu())
		btn.custom_minimum_size = Vector2(104, 0)
		btn.disabled = not menu_at_bench or not Game.has_cost(r["cost"])
		row.add_child(btn)
		var info := "%s  ·  %s" % [cost_txt.trim_suffix(", "), Game.SKILL_NAMES[r["skill"]]]
		if r.has("min"):
			info += " ab %d" % roundi(r["min"])
		if Items.is_gear(rid):
			info += "  ·  " + Items.describe(rid)
		row.add_child(_label(info, 8, Color("d0d0e0")))
		col.add_child(row)


func _tab_shop(body: Control) -> void:
	var left := _column(body, menu_shop_name + " verkauft")
	for id in Items.SHOPS.get(menu_shop, []):
		var row := HBoxContainer.new()
		var iid: String = id
		var p := Items.price(id)
		var b := _button("%d G" % p, func():
			menu_msg = Game.buy(iid)
			Game.play_sfx("pickup", 0.0)
			_build_menu())
		b.custom_minimum_size = Vector2(40, 0)
		b.disabled = int(Game.inv["gold"]) < p
		row.add_child(b)
		var nm := Items.item_name(id) if id != "pfeile" else "10 Pfeile"
		var d := Items.describe(id)
		var sl := _label(nm + ("  (" + d + ")" if d != "" else ""), 8, Items.rarity_color(id) if Items.is_gear(id) else Color.WHITE)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sl)
		left.add_child(row)
	var right := _column(body, "Verkaufen")
	var items := Game.sellables()
	if items.is_empty():
		right.add_child(_label("Du hast nichts zu verkaufen.", 8, Color("c0c0d0")))
	for id in items:
		var row := HBoxContainer.new()
		var sid: String = id
		var g := maxi(1, int(Items.price(id) * 0.4))
		row.add_child(_button("+%d G" % g, func():
			menu_msg = Game.sell(sid)
			Game.play_sfx("pickup", 0.0)
			_build_menu()))
		row.add_child(_label("%s x%d" % [Items.item_name(id), Game.inv[id]], 8, Items.rarity_color(id) if Items.is_gear(id) else Color.WHITE))
		right.add_child(row)


func _button(text_: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text_
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 9)
	var n := StyleBoxFlat.new()
	n.bg_color = Color("2e2848")
	n.set_corner_radius_all(4)
	n.set_content_margin_all(3)
	n.content_margin_left = 6
	n.content_margin_right = 6
	var h := n.duplicate()
	h.bg_color = Color("443a68")
	var d := n.duplicate()
	d.bg_color = Color("1e1a2e")
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("disabled", d)
	b.pressed.connect(cb)
	return b


func _label(s: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l
