class_name Ui
extends RefCounted
## Shared look for the modern interface: fonts, colours, theme, item icons.

const GOLD := Color("e2c07c")
const GOLD_DIM := Color("8a7448")
const TEXT := Color("ece6d8")
const TEXT_DIM := Color("9d978a")
const PANEL := Color(0.045, 0.05, 0.065, 0.94)
const PANEL_2 := Color(0.085, 0.09, 0.11, 0.95)
const GOOD := Color("7ee07a")
const BAD := Color("f07060")

static var _title_font: Font
static var _body_font: Font
static var _theme: Theme


static func title_font() -> Font:
	if _title_font == null:
		_title_font = load("res://fonts/Cinzel-Bold.woff2")
	return _title_font


static func body_font() -> Font:
	if _body_font == null:
		_body_font = load("res://fonts/AlegreyaSans-Medium.woff2")
	return _body_font


static func box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 3, margin := 4.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


static func theme() -> Theme:
	if _theme:
		return _theme
	var th := Theme.new()
	th.default_font = body_font()
	th.default_font_size = 9
	# buttons
	var n := box(Color(0.12, 0.12, 0.15, 0.95), Color(0.36, 0.31, 0.22), 1, 3, 3)
	n.content_margin_left = 7
	n.content_margin_right = 7
	var h := box(Color(0.2, 0.18, 0.16, 0.98), GOLD_DIM, 1, 3, 3)
	h.content_margin_left = 7
	h.content_margin_right = 7
	var p := box(Color(0.3, 0.25, 0.16, 1.0), GOLD, 1, 3, 3)
	p.content_margin_left = 7
	p.content_margin_right = 7
	var d := box(Color(0.08, 0.08, 0.1, 0.8), Color(0.2, 0.2, 0.22), 1, 3, 3)
	d.content_margin_left = 7
	d.content_margin_right = 7
	th.set_stylebox("normal", "Button", n)
	th.set_stylebox("hover", "Button", h)
	th.set_stylebox("pressed", "Button", p)
	th.set_stylebox("disabled", "Button", d)
	var fb := StyleBoxFlat.new()
	fb.draw_center = false
	fb.border_color = Color(1.0, 0.85, 0.45)
	fb.set_border_width_all(1)
	fb.set_corner_radius_all(3)
	fb.set_expand_margin_all(1.0)
	th.set_stylebox("focus", "Button", fb)
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", Color("fff4d8"))
	th.set_color("font_pressed_color", "Button", GOLD)
	th.set_color("font_disabled_color", "Button", Color(0.45, 0.44, 0.42))
	th.set_font_size("font_size", "Button", 9)
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.7))
	# scrollbars
	var grab := box(Color(0.5, 0.42, 0.28, 0.8), Color(0, 0, 0, 0), 0, 2, 0)
	var track := box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0, 2, 0)
	for sbn in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("grabber", sbn, grab)
		th.set_stylebox("grabber_highlight", sbn, grab)
		th.set_stylebox("grabber_pressed", sbn, grab)
		th.set_stylebox("scroll", sbn, track)
	th.set_constant("scroll_size", "VScrollBar", 4)
	th.set_stylebox("panel", "PanelContainer", box(PANEL_2, Color(1, 1, 1, 0.06), 1, 3, 5))
	th.set_stylebox("panel", "TooltipPanel", box(Color(0.04, 0.04, 0.06, 0.97), GOLD_DIM, 1, 3, 5))
	th.set_color("font_color", "TooltipLabel", TEXT)
	th.set_font_size("font_size", "TooltipLabel", 8)
	_theme = th
	return th


static func label(text: String, size := 9, col := TEXT, title_style := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if title_style:
		l.add_theme_font_override("font", title_font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func slot_kind(id: String) -> String:
	if Items.is_gem(id):
		return "gem_" + id.split(":")[1]
	var d := Items.def(id)
	if d.is_empty():
		if id.ends_with("pfeile"):
			return "pfeile"
		if id in ["frostkristall", "sonnenstaub", "rissglas", "golemkern"] or id.begins_with("rolle_"):
			return "essenz"
		if id in ["spinnenseide", "chitin"]:
			return "felle"
		if id in ["giftdruese", "pilze"]:
			return "kraeuter"
		if id in ["trank_klein", "manatrank", "kraft", "schutz"]:
			return "trank"
		if id in ["forelle", "aal", "eisfisch", "goldkarpfen", "schattenfisch", "riesenhecht"]:
			return "fisch"
		if id in ["bratfisch", "aaleintopf", "eissuppe", "karpfen_gewuerzt", "schattenmahl", "festmahl"]:
			return "mahl"
		if id == "angel":
			return "bogen"
		if Deco.is_item(id):
			return "moebel"
		if Farm.CROPS.has(id) or id.begins_with("saat_") or id in ["ei", "milch", "wolle", "futter"]:
			return "farm_" + id
		if id in ["gemuesesuppe", "omelett", "kuerbiskuchen", "erdbeermilch", "maisbrot", "frosttorte"]:
			return "mahl"
		if id == "fackel":
			return "holz"
		if id in ["zuegel", "boot"]:
			return "felle" if id == "zuegel" else "holz"
		if id == "seekarte":
			return "ring"
		if id in ["perle", "festmarke", "festgut"]:
			return "essenz"
		if id in ["schluessel", "ring_key"]:
			return "ring"
		return id
	var base: String = str(d.get("base", id))
	if base in ["kriegsaxt", "streitkolben"]:
		return "axe"
	if base in ["kampfstab", "zauberstab"]:
		return "staff"
	if base == "dolch":
		return "dagger"
	if base == "armbrust":
		return "crossbow"
	return str(d["slot"])


## Draws a simple vector icon for an item or slot kind inside rect r.
static func draw_icon(ci: CanvasItem, kind: String, r: Rect2, col: Color) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.36
	var metal := col
	var dark := col.darkened(0.45)
	if kind == "moebel":
		var wd := Color("a87444")
		ci.draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.1), Vector2(s * 1.2, s * 0.25)), wd)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.6, -s), Vector2(s * 0.22, s * 1.9)), wd.darkened(0.15))
		ci.draw_rect(Rect2(c + Vector2(s * 0.4, -s * 0.1), Vector2(s * 0.2, s)), wd.darkened(0.15))
		ci.draw_rect(Rect2(c + Vector2(-s * 0.6, -s), Vector2(s * 0.8, s * 0.2)), wd.lightened(0.15))
		return
	if kind.begins_with("farm_"):
		var fid := kind.substr(5)
		if fid.begins_with("saat_"):
			var sc: Color = Farm.CROPS.get(fid.substr(5), [0, [], 0, Color.WHITE])[3]
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s * 0.5), c + Vector2(s * 0.7, -s * 0.5), c + Vector2(s * 0.6, s), c + Vector2(-s * 0.6, s)]), Color("c8a878"))
			ci.draw_circle(c + Vector2(0, s * 0.2), s * 0.35, sc)
			ci.draw_line(c + Vector2(-s * 0.7, -s * 0.5), c + Vector2(s * 0.7, -s * 0.5), Color("8a6a40"), 1.5)
			return
		match fid:
			"ei":
				ci.draw_set_transform(c, 0.0, Vector2(0.8, 1.0))
				ci.draw_circle(Vector2.ZERO, s * 0.75, Color("f2e8d4"))
				ci.draw_set_transform(Vector2.ZERO)
			"milch":
				ci.draw_rect(Rect2(c + Vector2(-s * 0.5, -s * 0.4), Vector2(s, s * 1.4)), Color("f4f4f0"))
				ci.draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.8), Vector2(s * 0.6, s * 0.4)), Color("d8d8d0"))
				ci.draw_rect(Rect2(c + Vector2(-s * 0.5, s * 0.1), Vector2(s, s * 0.35)), Color("6a9ad8"))
			"wolle":
				for i in 5:
					ci.draw_circle(c + Vector2(cos(i * 1.25) * s * 0.45, sin(i * 1.25) * s * 0.35), s * 0.4, Color("efe8da"))
			"futter":
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, -s * 0.2), c + Vector2(s * 0.6, -s * 0.2), c + Vector2(s * 0.7, s), c + Vector2(-s * 0.7, s)]), Color("b89a60"))
				ci.draw_circle(c + Vector2(0, -s * 0.35), s * 0.4, Color("e8c860"))
			_:
				var fc: Color = Farm.CROPS.get(fid, [0, [], 0, Color.WHITE])[3]
				ci.draw_circle(c + Vector2(0, s * 0.15), s * 0.7, fc)
				ci.draw_circle(c + Vector2(-s * 0.2, -s * 0.1), s * 0.22, fc.lightened(0.35))
				ci.draw_line(c + Vector2(0, -s * 0.5), c + Vector2(s * 0.25, -s), Color("4a8a3a"), 2.0, true)
		return
	if kind.begins_with("gem_"):
		var gc: Color = Items.GEMS.get(kind.substr(4), {"col": Color.WHITE})["col"]
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, -s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.8, -s * 0.2)]), gc)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, -s * 0.2), c + Vector2(0, -s * 0.1)]), gc.lightened(0.4))
		ci.draw_polyline(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, -s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.8, -s * 0.2), c + Vector2(0, -s)]), gc.darkened(0.4), 1.0, true)
		return
	match kind:
		"waffe":
			ci.draw_line(c + Vector2(-s, s), c + Vector2(s * 0.9, -s * 0.9), metal, s * 0.28, true)
			ci.draw_line(c + Vector2(-s * 0.75, s * 0.25), c + Vector2(-s * 0.25, s * 0.75), Color("c8a050"), s * 0.22, true)
			ci.draw_circle(c + Vector2(-s * 1.05, s * 1.05), s * 0.16, Color("c8a050"))
		"dagger":
			ci.draw_line(c + Vector2(-s * 0.6, s * 0.6), c + Vector2(s * 0.6, -s * 0.6), metal, s * 0.3, true)
			ci.draw_line(c + Vector2(-s * 0.55, s * 0.05), c + Vector2(-s * 0.05, s * 0.55), Color("c8a050"), s * 0.2, true)
		"axe":
			ci.draw_line(c + Vector2(-s, s), c + Vector2(s * 0.6, -s * 0.6), Color("8a6a40"), s * 0.18, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s * 1.0), c + Vector2(s * 1.0, -s * 0.2), c + Vector2(s * 0.9, -s * 0.9)]), metal)
		"staff":
			ci.draw_line(c + Vector2(-s, s), c + Vector2(s * 0.7, -s * 0.7), Color("8a6a40"), s * 0.18, true)
			ci.draw_circle(c + Vector2(s * 0.8, -s * 0.8), s * 0.3, Color(0.6, 0.85, 1.0))
		"bogen", "crossbow":
			ci.draw_arc(c + Vector2(-s * 0.5, 0), s * 1.05, -PI / 2.5, PI / 2.5, 14, Color("a07a48"), s * 0.2, true)
			ci.draw_line(c + Vector2(-s * 0.5 + s * 0.35, -s), c + Vector2(-s * 0.5 + s * 0.35, s), Color(1, 1, 1, 0.7), 1.0, true)
			ci.draw_line(c + Vector2(-s * 0.4, 0), c + Vector2(s * 1.0, 0), metal, s * 0.12, true)
		"ruestung":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.9, -s * 0.7), c + Vector2(-s * 0.35, -s * 0.95), c + Vector2(0, -s * 0.6),
				c + Vector2(s * 0.35, -s * 0.95), c + Vector2(s * 0.9, -s * 0.7), c + Vector2(s * 0.7, s * 0.05), c + Vector2(s * 0.6, s * 1.0),
				c + Vector2(-s * 0.6, s * 1.0), c + Vector2(-s * 0.7, s * 0.05)]), metal)
			ci.draw_line(c + Vector2(0, -s * 0.55), c + Vector2(0, s * 0.95), dark, 1.0, true)
		"helm":
			ci.draw_arc(c + Vector2(0, s * 0.2), s * 0.85, PI, TAU, 16, metal, s * 0.55, true)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.85, s * 0.15), Vector2(s * 1.7, s * 0.3)), metal)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.3), Vector2(s * 0.2, s * 0.9)), dark)
		"schild":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.85, -s * 0.9), c + Vector2(s * 0.85, -s * 0.9), c + Vector2(s * 0.8, s * 0.1), c + Vector2(0, s * 1.05), c + Vector2(-s * 0.8, s * 0.1)]), metal)
			ci.draw_line(c + Vector2(0, -s * 0.8), c + Vector2(0, s * 0.85), dark, s * 0.18, true)
		"handschuhe":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.2), Vector2(s * 1.0, s * 1.0)), metal)
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-s * 0.55 + i * s * 0.26, -s * 0.9), Vector2(s * 0.2, s * 0.75)), metal)
			ci.draw_rect(Rect2(c + Vector2(s * 0.45, -s * 0.1), Vector2(s * 0.4, s * 0.2)), metal)
		"stiefel":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.5, -s * 1.0), c + Vector2(s * 0.2, -s * 1.0), c + Vector2(s * 0.2, s * 0.35),
				c + Vector2(s * 1.0, s * 0.55), c + Vector2(s * 1.0, s * 0.95), c + Vector2(-s * 0.5, s * 0.95)]), metal)
		"umhang":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.4, -s * 0.95), c + Vector2(s * 0.4, -s * 0.95), c + Vector2(s * 0.95, s * 0.95), c + Vector2(-s * 0.95, s * 0.95)]), metal)
			ci.draw_line(c + Vector2(-s * 0.2, -s * 0.6), c + Vector2(-s * 0.4, s * 0.9), dark, 1.0, true)
			ci.draw_line(c + Vector2(s * 0.2, -s * 0.6), c + Vector2(s * 0.4, s * 0.9), dark, 1.0, true)
		"amulett":
			ci.draw_arc(c + Vector2(0, -s * 0.4), s * 0.65, 0, PI, 16, Color("c8a050"), 1.2, true)
			ci.draw_circle(c + Vector2(0, s * 0.45), s * 0.42, metal)
			ci.draw_circle(c + Vector2(-s * 0.1, s * 0.35), s * 0.12, Color(1, 1, 1, 0.6))
		"ring":
			ci.draw_arc(c + Vector2(0, s * 0.2), s * 0.6, 0, TAU, 20, Color("d8b060"), s * 0.25, true)
			ci.draw_circle(c + Vector2(0, -s * 0.45), s * 0.3, metal)
		"trank":
			ci.draw_circle(c + Vector2(0, s * 0.3), s * 0.7, Color("e04858"))
			ci.draw_rect(Rect2(c + Vector2(-s * 0.2, -s * 0.95), Vector2(s * 0.4, s * 0.6)), Color(0.85, 0.85, 0.9))
		"holz":
			for i in 3:
				ci.draw_line(c + Vector2(-s, s * (0.5 - i * 0.45)), c + Vector2(s, s * (0.2 - i * 0.45)), Color("8a5a30"), s * 0.35, true)
		"erz":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s * 0.5, -s * 0.6), c + Vector2(s * 0.4, -s * 0.8), c + Vector2(s, s * 0.2), c + Vector2(s * 0.3, s * 0.9)]), Color("7a7a84"))
			ci.draw_circle(c + Vector2(-s * 0.2, 0), s * 0.15, Color("90c8ff"))
			ci.draw_circle(c + Vector2(s * 0.35, s * 0.2), s * 0.12, Color("90c8ff"))
		"felle":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.5), c + Vector2(-s * 0.3, -s * 0.8), c + Vector2(s * 0.3, -s * 0.8), c + Vector2(s, -s * 0.5), c + Vector2(s * 0.7, s * 0.9), c + Vector2(-s * 0.7, s * 0.9)]), Color("9a7048"))
		"essenz":
			ci.draw_circle(c, s * 0.8, Color(0.55, 0.4, 1.0, 0.35))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.5, 0), c + Vector2(0, s), c + Vector2(-s * 0.5, 0)]), Color("c0a0ff"))
		"pfeile":
			ci.draw_line(c + Vector2(-s, s), c + Vector2(s, -s), Color("c8a060"), 1.6, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s), c + Vector2(s * 0.3, -s * 0.8), c + Vector2(s * 0.8, -s * 0.3)]), metal)
			ci.draw_line(c + Vector2(-s, s), c + Vector2(-s * 0.5, s * 0.9), Color.WHITE, 1.2, true)
			ci.draw_line(c + Vector2(-s, s), c + Vector2(-s * 0.9, s * 0.5), Color.WHITE, 1.2, true)
		"fisch":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.2, -s * 0.5), c + Vector2(s * 0.5, -s * 0.2),
				c + Vector2(s * 0.5, s * 0.2), c + Vector2(-s * 0.2, s * 0.5)]), Color("7ab0d8"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.45, 0), c + Vector2(s, -s * 0.45), c + Vector2(s, s * 0.45)]), Color("5a8ab0"))
			ci.draw_circle(c + Vector2(-s * 0.55, -s * 0.08), s * 0.09, Color("1a1a24"))
		"mahl":
			ci.draw_arc(c + Vector2(0, s * 0.1), s * 0.85, 0.0, PI, 16, Color("c8b8a0"), s * 0.25, true)
			ci.draw_line(c + Vector2(-s * 0.95, s * 0.1), c + Vector2(s * 0.95, s * 0.1), Color("c8b8a0"), s * 0.2, true)
			ci.draw_circle(c + Vector2(0, -s * 0.05), s * 0.45, Color("d89040"))
			ci.draw_line(c + Vector2(-s * 0.2, -s * 0.5), c + Vector2(-s * 0.1, -s * 1.0), Color(1, 1, 1, 0.5), s * 0.1, true)
			ci.draw_line(c + Vector2(s * 0.2, -s * 0.5), c + Vector2(s * 0.3, -s * 1.0), Color(1, 1, 1, 0.5), s * 0.1, true)
		"kraeuter", "pilze":
			ci.draw_line(c + Vector2(0, s), c + Vector2(0, -s * 0.2), Color("4a8a3a"), 1.5, true)
			ci.draw_circle(c + Vector2(-s * 0.35, -s * 0.3), s * 0.4, Color("6a8aff") if kind == "kraeuter" else Color("a060d0"))
			ci.draw_circle(c + Vector2(s * 0.35, -s * 0.45), s * 0.35, Color("6a8aff") if kind == "kraeuter" else Color("a060d0"))
		_:
			ci.draw_circle(c, s * 0.6, metal)


static func tier_color(id: String) -> Color:
	var t := int(Items.def(id).get("tier", 0))
	const TC := [Color("b8b8c0"), Color("d0d8e8"), Color("a8d8ff"), Color("ffd070"), Color("ff7860"), Color("d8a0ff"),
		Color("80f0ff"), Color("e070ff"), Color("90ff90"), Color("fff0b0")]
	return TC[clampi(t, 0, TC.size() - 1)]


## Item slot widget: frame coloured by rarity, icon, count. Emits pressed.
class Slot:
	extends Button
	var item_id := ""
	var slot_kind := ""
	var count := 0
	var selected := false
	var equipped := false
	## crafting list: show the count also when it is 1 (0 = nothing craftable, no badge)
	var show_one := false

	func _init(id: String, kind: String, n := 0, sz := 22.0) -> void:
		item_id = id
		slot_kind = kind
		count = n
		custom_minimum_size = Vector2(sz, sz)
		focus_mode = Control.FOCUS_ALL if Game.pad else Control.FOCUS_NONE
		flat = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		if id != "":
			tooltip_text = Items.item_name(id) + ("\n" + Items.describe(id) if Items.describe(id) != "" else "")

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rar := int(Items.def(item_id).get("rarity", 0)) if item_id != "" else 0
		var rc: Color = Items.RARITY_COLORS[rar] if item_id != "" and Items.is_gear(item_id) else Color(0.4, 0.38, 0.34)
		draw_rect(r, Color(0.03, 0.03, 0.04, 0.9))
		if item_id != "" and rar > 0:
			draw_rect(r.grow(-1), Color(rc.r, rc.g, rc.b, 0.12))
		draw_rect(r.grow(-0.5), rc if item_id != "" else Color(0.25, 0.24, 0.22), false, 1.0)
		if is_hovered() or selected:
			draw_rect(r.grow(-1.5), Ui.GOLD if selected else Color(1, 1, 1, 0.4), false, 1.0)
		if item_id != "":
			var kind := Ui.slot_kind(item_id)
			Ui.draw_icon(self, kind, r.grow(-2), Ui.tier_color(item_id) if Items.is_gear(item_id) else Color.WHITE)
			if count > 1 or (show_one and count == 1):
				var f := Ui.body_font()
				draw_string_outline(f, Vector2(r.size.x - 9, r.size.y - 2), str(count), HORIZONTAL_ALIGNMENT_RIGHT, 8, 7, 2, Color.BLACK)
				draw_string(f, Vector2(r.size.x - 9, r.size.y - 2), str(count), HORIZONTAL_ALIGNMENT_RIGHT, 8, 7, Color.WHITE)
			if equipped:
				draw_circle(Vector2(4, 4), 2.0, Ui.GOLD)
		elif slot_kind != "":
			Ui.draw_icon(self, slot_kind, r.grow(-3), Color(1, 1, 1, 0.13))
