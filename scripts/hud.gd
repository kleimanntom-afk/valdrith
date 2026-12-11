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
			open_menu(false)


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


func _draw_bars() -> void:
	var mh := Game.max_hp()
	var mm := Game.max_mana()
	draw_rect(Rect2(6, 6, 92, 9), Color("1a1424"))
	draw_rect(Rect2(7, 7, 90.0 * clampf(Game.hp / mh, 0, 1), 7), Color("d03838"))
	draw_rect(Rect2(7, 7, 90.0 * clampf(Game.hp / mh, 0, 1), 2), Color("f07070"))
	_text("LP %d/%d" % [ceili(Game.hp), ceili(mh)], Vector2(102, 14), 8, Color.WHITE)
	draw_rect(Rect2(6, 17, 92, 6), Color("1a1424"))
	draw_rect(Rect2(7, 18, 90.0 * clampf(Game.mana / mm, 0, 1), 4), Color("3a70e0"))
	_text("Mana %d" % floori(Game.mana), Vector2(102, 24), 7, Color("b0c8ff"))
	_text("Pfeile %d   Tränke %d   Gold %d" % [Game.inv["pfeile"], Game.inv["trank"], Game.inv["gold"]], Vector2(7, 35), 8, Color("f0e0c0"))
	if Game.flags.get("moorstiefel", false):
		_text("Moorstiefel", Vector2(7, 55 if Game.inv["schluessel"] > 0 else 45), 8, Color("a0e080"))
	if Game.inv["schluessel"] > 0:
		_text("Schlüssel %d" % Game.inv["schluessel"], Vector2(7, 45), 8, Color("ffe060"))


func _draw_controls(s: Vector2) -> void:
	# joystick
	var o := joy_origin if joy_index != -1 else Vector2(58, s.y - 56)
	var alpha := 0.35 if joy_index != -1 else 0.15
	draw_circle(o, 30.0, Color(1, 1, 1, alpha * 0.5))
	draw_arc(o, 30.0, 0, TAU, 32, Color(1, 1, 1, alpha), 1.5)
	draw_circle(o + joy_vec * 30.0, 12.0, Color(1, 1, 1, alpha + 0.15))
	for b in buttons:
		var pressed: bool = b["id"] in held.values()
		var c: Color = b["col"]
		c.a = 0.75 if pressed else 0.45
		draw_circle(b["pos"], b["r"], c)
		draw_arc(b["pos"], b["r"], 0, TAU, 32, Color(1, 1, 1, 0.5), 1.2)
		var label: String = b["label"]
		var fs := 8 if b["r"] > 15.0 else 6
		_text_c(label, b["pos"] + Vector2(0, fs * 0.35), fs, Color(1, 1, 1, 0.9))
	# cooldown hint on magic: show cost
	if Game.flags.get("feuerball", false):
		var mb = buttons[2]
		_text_c("%d" % ceili(Game.spell_cost()), mb["pos"] + Vector2(0, 12), 6, Color("b0c8ff"))


func _draw_dialog(s: Vector2) -> void:
	var r := Rect2(16, s.y - 82, s.x - 32, 74)
	draw_rect(r.grow(2), Color("e8d0a0"))
	draw_rect(r, Color("1e1830"))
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
func open_menu(at_bench: bool) -> void:
	menu_at_bench = at_bench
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
	sb.bg_color = Color(0.09, 0.07, 0.15, 0.96)
	sb.border_color = Color("e8d0a0")
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(14, 8)
	panel.size = Vector2(s.x - 28, s.y - 16)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	menu = panel
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)
	# --- left: skills
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(170, 0)
	left.add_theme_constant_override("separation", 3)
	hb.add_child(left)
	left.add_child(_label("Fähigkeiten", 11, Color("ffd860")))
	for k in Game.SKILL_ORDER:
		var row := HBoxContainer.new()
		var l := _label(Game.SKILL_NAMES[k], 9, Color.WHITE)
		l.custom_minimum_size = Vector2(88, 0)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(48, 7)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = 100.0
		bar.value = Game.skills[k]
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("e8c040")
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("3a3450")
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", bg)
		row.add_child(bar)
		row.add_child(_label(" %.1f" % Game.skills[k], 9, Color("ffe080")))
		left.add_child(row)
	left.add_child(_label("LP %d  ·  Mana %d  ·  Klinge +%d" % [roundi(Game.max_hp()), roundi(Game.max_mana()), Game.weapon_bonus], 8, Color("c0c0d0")))
	left.add_child(_label("Schaden: Schwert %.1f · Bogen %.1f" % [Game.sword_damage(), Game.bow_damage()], 8, Color("c0c0d0")))
	if Game.flags.get("feuerball", false):
		left.add_child(_label("Feuerball %.1f (Kosten %.1f Mana)" % [Game.spell_damage(), Game.spell_cost()], 8, Color("c0c0d0")))
	var inv_text := ""
	for k in ["holz", "kraeuter", "erz", "pilze", "pfeile", "trank", "gold", "schluessel", "splitter"]:
		if Game.inv.get(k, 0) > 0 or k in ["holz", "kraeuter", "erz"]:
			inv_text += "%s: %d   " % [Game.ITEM_NAMES[k], Game.inv[k]]
	left.add_child(_label("Inventar", 11, Color("ffd860")))
	var il := _label(inv_text, 8, Color.WHITE)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD
	il.custom_minimum_size = Vector2(170, 0)
	left.add_child(il)
	# --- right: crafting & system
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	hb.add_child(right)
	right.add_child(_label("Werkbank" if menu_at_bench else "Herstellen", 11, Color("ffd860")))
	if not menu_at_bench:
		var hint := _label("Stell dich an die Werkbank in Hollerbrunn (beim Schmied) und drücke Aktion.", 8, Color("c0c0d0"))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(hint)
	for r in Game.RECIPES:
		var cost_txt := ""
		for c in r["cost"]:
			cost_txt += "%d %s " % [r["cost"][c], Game.ITEM_NAMES[c]]
		var btn := Button.new()
		btn.text = "%s  (%s)" % [r["name"], cost_txt.strip_edges()]
		btn.disabled = not menu_at_bench or not Game.has_cost(r["cost"])
		btn.focus_mode = Control.FOCUS_NONE
		var rid: String = r["id"]
		btn.pressed.connect(func():
			menu_msg = Game.craft(rid)
			Game.play_sfx("craft", 0.05)
			_build_menu())
		right.add_child(btn)
	if menu_msg != "":
		var ml := _label(menu_msg, 9, Color("a0ffa0"))
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		right.add_child(ml)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	right.add_child(row2)
	var newb := Button.new()
	newb.text = "Wirklich neu starten?" if confirm_new else "Neues Spiel"
	newb.focus_mode = Control.FOCUS_NONE
	newb.pressed.connect(func():
		if confirm_new:
			Game.new_game()
			close_menu()
			main.load_map("overworld", "start")
		else:
			confirm_new = true
			_build_menu())
	row2.add_child(newb)
	var close := Button.new()
	close.text = "   Weiter   "
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(close_menu)
	row2.add_child(close)


func _label(s: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l
