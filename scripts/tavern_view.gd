class_name TavernView
extends RefCounted
## Drawn widgets for the tavern games: bone dice that tumble, rune cards with god symbols,
## a trick view that shows which card takes the trick and why, and the suit circle.

const ROLL_MS := 750
const CARD_SIZE := Vector2(30, 42)


static func now() -> int:
	return Time.get_ticks_msec()


## Remaining time (seconds) until an animation that started at `t0` has finished.
static func left(t0: int, ms := ROLL_MS) -> float:
	return maxf(0.0, float(t0 + ms - now()) / 1000.0)


## Fade a control in once the dice / cards have landed (survives menu rebuilds).
static func reveal(c: CanvasItem, t0: int, ms := ROLL_MS) -> void:
	var l := left(t0, ms)
	if l <= 0.0:
		return
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(l)
	tw.tween_property(c, "modulate:a", 1.0, 0.18)


# ------------------------------------------------------------------ symbols
static func draw_suit(ci: CanvasItem, suit: String, c: Vector2, r: float, col: Color, bg: Color) -> void:
	match suit:
		"solis":
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2.from_angle(a) * r * 0.62, c + Vector2.from_angle(a) * r, col, maxf(1.0, r * 0.14), true)
			ci.draw_circle(c, r * 0.48, col)
			ci.draw_circle(c, r * 0.3, col.lightened(0.35))
		"umbra":
			ci.draw_circle(c, r * 0.82, col)
			ci.draw_circle(c + Vector2(r * 0.38, -r * 0.22), r * 0.7, bg)
			ci.draw_circle(c + Vector2(r * 0.55, r * 0.55), r * 0.1, col)
			ci.draw_circle(c + Vector2(r * 0.75, -r * 0.7), r * 0.08, col)
		"gaia":
			var pts := PackedVector2Array()
			for i in 13:
				var t := float(i) / 12.0
				pts.append(c + Vector2(-r * 0.55 + t * r * 1.1, -r * 0.85 + t * r * 1.5) + Vector2(1, -1).normalized() * sin(t * PI) * r * -0.5)
			for i in 13:
				var t := 1.0 - float(i) / 12.0
				pts.append(c + Vector2(-r * 0.55 + t * r * 1.1, -r * 0.85 + t * r * 1.5) + Vector2(1, -1).normalized() * sin(t * PI) * r * 0.5)
			ci.draw_colored_polygon(pts, col)
			ci.draw_line(c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, r * 0.6), bg, maxf(1.0, r * 0.1), true)
			ci.draw_line(c + Vector2(r * 0.5, r * 0.6), c + Vector2(r * 0.7, r * 0.95), col, maxf(1.0, r * 0.12), true)
		"ferrum":
			# anvil
			var a := PackedVector2Array([
				c + Vector2(-r * 0.95, -r * 0.45), c + Vector2(r * 0.85, -r * 0.45), c + Vector2(r * 0.55, -r * 0.1),
				c + Vector2(r * 0.25, -r * 0.1), c + Vector2(r * 0.25, r * 0.35), c + Vector2(r * 0.6, r * 0.75),
				c + Vector2(-r * 0.6, r * 0.75), c + Vector2(-r * 0.25, r * 0.35), c + Vector2(-r * 0.25, -r * 0.1),
				c + Vector2(-r * 0.6, -r * 0.1)])
			ci.draw_colored_polygon(a, col)
			ci.draw_line(c + Vector2(-r * 0.2, -r * 0.95), c + Vector2(r * 0.5, -r * 0.6), col.lightened(0.3), maxf(1.0, r * 0.16), true)


static func card_reason(a: Array, b: Array) -> String:
	if Tavern.BEATS[a[0]] == b[0]:
		return "%s sticht %s" % [Tavern.SUIT_NAMES[a[0]], Tavern.SUIT_NAMES[b[0]]]
	if Tavern.BEATS[b[0]] == a[0]:
		return "%s sticht %s" % [Tavern.SUIT_NAMES[b[0]], Tavern.SUIT_NAMES[a[0]]]
	if int(a[1]) == int(b[1]):
		return "Gleicher Wert, kein Vorrang"
	return "Kein Vorrang · %d schlägt %d" % [maxi(int(a[1]), int(b[1])), mini(int(a[1]), int(b[1]))]


# ------------------------------------------------------------------ die
class Die:
	extends Button
	var value := 1
	var held := false
	var npc := false
	var t0 := 0
	var rolling := false
	var _shown := 1
	var _next_flip := 0

	func _init(v: int, is_npc := false, roll_t := 0, rolls := false, sz := 24.0) -> void:
		value = v
		npc = is_npc
		t0 = roll_t
		rolling = rolls
		_shown = v
		custom_minimum_size = Vector2(sz, sz + 6)
		flat = true
		focus_mode = Control.FOCUS_ALL if Game.pad else Control.FOCUS_NONE
		set_process(rolls)

	func _process(_d: float) -> void:
		if TavernView.now() >= t0 + TavernView.ROLL_MS:
			set_process(false)
			rolling = false
		elif TavernView.now() >= _next_flip:
			_shown = randi_range(1, 6)
			_next_flip = TavernView.now() + 55
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x, size.y - 6) - 2
		var k := 0.0
		if rolling:
			k = clampf(1.0 - float(TavernView.now() - t0) / TavernView.ROLL_MS, 0.0, 1.0)
		var bounce := absf(sin(k * PI * 3.0)) * 6.0 * k
		var c := Vector2(size.x / 2.0, 3 + s / 2.0 + 3 - bounce)
		if held:
			c.y -= 2
		var ang := k * k * 9.0 * (1.0 if (get_index() % 2) == 0 else -1.0)
		var v := _shown if rolling else value
		# shadow
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_set_transform(Vector2(size.x / 2.0, size.y - 4), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, s * 0.42 * (1.0 - bounce / 12.0), Color(0, 0, 0, 0.3))
		draw_set_transform(c, ang, Vector2.ONE)
		var r := Rect2(Vector2(-s / 2.0, -s / 2.0), Vector2(s, s))
		var body := Color("e9dfc6") if not npc else Color("c9b48e")
		var edge := Color("8a7a5a")
		if held:
			edge = Ui.GOLD
		elif is_hovered() and not disabled:
			edge = Color(1, 1, 1, 0.8)
		draw_style_box(Ui.box(body, edge, 2 if held else 1, int(s * 0.22), 0), r)
		draw_rect(Rect2(r.position + Vector2(2, s * 0.62), Vector2(s - 4, s * 0.3)), Color(0, 0, 0, 0.08))
		var pc := Color("3a1f14") if v != 1 else Color("9a2018")
		var q := s * 0.27
		var pr := s * 0.085
		for p in TavernView._pips(v):
			draw_circle(Vector2(p.x * q, p.y * q), pr, pc)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if held:
			var f := Ui.body_font()
			draw_string(f, Vector2(0, size.y), "halten", HORIZONTAL_ALIGNMENT_CENTER, size.x, 6, Ui.GOLD)


static func _pips(v: int) -> Array:
	match v:
		1: return [Vector2(0, 0)]
		2: return [Vector2(-1, -1), Vector2(1, 1)]
		3: return [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)]
		4: return [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
		5: return [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)]
	return [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]


## A row of five dice. `mask` marks the dice that are tumbling right now.
static func dice_row(vals: Array, npc: bool, t0: int, mask: Array, held: Array = [], on_click := Callable()) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in vals.size():
		var rolls: bool = left(t0) > 0.0 and (mask.is_empty() or bool(mask[i]))
		var d := Die.new(int(vals[i]), npc, t0, rolls)
		d.held = held.size() > i and bool(held[i])
		if on_click.is_valid():
			var di: int = i
			d.pressed.connect(func(): on_click.call(di))
		else:
			d.disabled = true
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(d)
	return row


# ------------------------------------------------------------------ card
class Card:
	extends Button
	var card: Array = []
	var back := false
	var mark := 0          ## 1 = took the trick, -1 = lost it
	var t0 := 0            ## slide-in start
	var from_top := true
	var lift := 0.0

	func _init(c: Array, is_back := false, appear_t := 0, top := true, scale_k := 1.0) -> void:
		card = c
		back = is_back
		t0 = appear_t
		from_top = top
		custom_minimum_size = TavernView.CARD_SIZE * scale_k + Vector2(0, 4)
		flat = true
		focus_mode = Control.FOCUS_ALL if Game.pad else Control.FOCUS_NONE
		set_process(TavernView.left(t0, 350) > 0.0)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _process(_d: float) -> void:
		if TavernView.left(t0, 350) <= 0.0:
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var k := clampf(TavernView.left(t0, 350) / 0.35, 0.0, 1.0)
		var off := Vector2(0, (-1.0 if from_top else 1.0) * 26.0 * k * k)
		var up := 3.0 if (not disabled and (is_hovered() or has_focus())) else 0.0
		var r := Rect2(Vector2(0, 4 - up) + off, size - Vector2(0, 4))
		var a := 1.0 - k
		if mark < 0:
			a *= 0.45
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(r.position + Vector2(1.5, 2), r.size), Color(0, 0, 0, 0.35 * a))
		if back:
			draw_style_box(Ui.box(Color(0.16, 0.1, 0.2, a), Color(Ui.GOLD_DIM, a), 1, 3, 0), r)
			var cc := r.get_center()
			for i in 4:
				var rr := r.size.x * (0.12 + i * 0.07)
				draw_arc(cc, rr, 0, TAU, 20, Color(Ui.GOLD_DIM, 0.6 * a), 1.0, true)
			draw_line(cc + Vector2(0, -r.size.y * 0.35), cc + Vector2(0, r.size.y * 0.35), Color(Ui.GOLD_DIM, 0.6 * a), 1.0)
			return
		var col: Color = Tavern.SUIT_COLS[card[0]]
		var bg := Color(0.09, 0.08, 0.11, a)
		var border := Color(col, a)
		if mark > 0:
			draw_style_box(Ui.box(Color(0, 0, 0, 0), Color(Ui.GOLD, 0.85 * a), 2, 5, 0), r.grow(2))
		draw_style_box(Ui.box(bg, border, 1, 3, 0), r)
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, r.size.y * 0.45)), Color(col, 0.07 * a))
		var f := Ui.title_font()
		var fs := int(maxf(7.0, r.size.x * 0.3))
		draw_string(f, r.position + Vector2(3, fs + 1), str(int(card[1])), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))
		var tiny := r.size.x < 22.0
		TavernView.draw_suit(self, card[0], r.get_center() + Vector2(1, 3 if tiny else 1), r.size.x * 0.3, Color(col, a), bg)
		if not tiny:
			draw_string(f, r.position + Vector2(0, r.size.y - 3), str(int(card[1])), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, int(fs * 0.7), Color(col, 0.6 * a))
			var bf := Ui.body_font()
			draw_string(bf, r.position + Vector2(0, r.size.y - 3), Tavern.SUIT_NAMES[card[0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(col, 0.75 * a))
		if mark > 0:
			_crown(Vector2(r.get_center().x, r.position.y - 1), Color(Ui.GOLD, a))
		if not disabled and (is_hovered() or has_focus()):
			draw_style_box(Ui.box(Color(0, 0, 0, 0), Color(1, 1, 1, 0.5), 1, 3, 0), r)

	func _crown(c: Vector2, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 2), c + Vector2(-5, -3), c + Vector2(-2.5, 0),
			c + Vector2(0, -4), c + Vector2(2.5, 0), c + Vector2(5, -3), c + Vector2(5, 2)]), col)


## Your card against the other card, with the winner marked and the reason below.
static func trick(mine: Array, theirs: Array, who_mine: String, who_theirs: String, t0 := 0, small := false) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2 if small else 4)
	var res := Tavern.card_vs(mine, theirs)
	var sk := 0.5 if small else 1.0
	if small:
		v.add_child(_centered(Ui.label(who_mine, 6, Ui.TEXT_DIM)))
	var a := VBoxContainer.new()
	a.add_theme_constant_override("separation", 0)
	if not small:
		a.add_child(_centered(Ui.label(who_mine, 6, Ui.TEXT_DIM)))
	var ca := Card.new(mine, false, t0, false, sk)
	ca.mark = res
	ca.disabled = true
	ca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_child(ca)
	row.add_child(a)
	var mid := Ui.label(("◀" if res > 0 else ("▶" if res < 0 else "=")) if small else ("◀ sticht" if res > 0 else ("sticht ▶" if res < 0 else "=")), 7 if small else 8, Ui.GOLD if res != 0 else Ui.TEXT_DIM)
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mid)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 0)
	if not small:
		b.add_child(_centered(Ui.label(who_theirs, 6, Ui.TEXT_DIM)))
	var cb := Card.new(theirs, false, t0, true, sk)
	cb.mark = -res
	cb.disabled = true
	cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cb)
	row.add_child(b)
	v.add_child(row)
	if small:
		return v
	var why := Ui.label(card_reason(mine, theirs), 6 if small else 7, Ui.GOLD if res != 0 else Ui.TEXT_DIM)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(why)
	reveal(mid, t0, 350)
	reveal(why, t0, 350)
	return v


static func _centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# ------------------------------------------------------------------ suit circle
## Which rune beats which: Solis → Umbra → Gaia → Ferrum → Solis.
class SuitCircle:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(80, 56)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var rad := Vector2(minf(size.x * 0.36, 30.0), minf(size.y * 0.36, 20.0))
		var pos := {}
		for i in Tavern.SUITS.size():
			var a := -PI / 2.0 + TAU * i / 4.0
			pos[Tavern.SUITS[i]] = c + Vector2(cos(a) * rad.x, sin(a) * rad.y)
		for s in Tavern.SUITS:
			var p0: Vector2 = pos[s]
			var p1: Vector2 = pos[Tavern.BEATS[s]]
			var d := (p1 - p0).normalized()
			var a0 := p0 + d * 8.0
			var a1 := p1 - d * 8.0
			draw_line(a0, a1, Ui.GOLD_DIM, 1.0, true)
			var n := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([a1, a1 - d * 4 + n * 2.2, a1 - d * 4 - n * 2.2]), Ui.GOLD_DIM)
		var bg := Color(0.06, 0.06, 0.08)
		for s in Tavern.SUITS:
			var p: Vector2 = pos[s]
			draw_circle(p, 7.0, bg)
			draw_arc(p, 7.0, 0, TAU, 20, Tavern.SUIT_COLS[s], 1.0, true)
			TavernView.draw_suit(self, s, p, 4.6, Tavern.SUIT_COLS[s], bg)
		draw_string(Ui.body_font(), Vector2(0, c.y + 2), "sticht", HORIZONTAL_ALIGNMENT_CENTER, size.x, 6, Ui.TEXT_DIM)
