class_name TalentTreeView
extends Control
## Talent tree drawn as a real node tree: one trunk per branch growing upwards, round nodes with icons,
## glowing links where talents are learned. Tap selects (info), tapping the selected node again learns it.

signal selected(id: String)
signal learned(id: String)

const BR_COL := {"krieger": Color("e07050"), "waldlaeufer": Color("70c060"), "magier": Color("9a7aff")}
const ICON := {"atk": "waffe", "atk_pct": "waffe", "crit": "dagger", "berserk": "axe", "special_dmg": "axe",
	"def": "ruestung", "block": "schild", "laststand": "helm", "hp": "trank", "leech": "trank", "potion": "trank",
	"res_fire": "amulett", "res_frost": "amulett", "res_poison": "amulett", "res_shadow": "amulett", "res_all": "ring",
	"bow": "bogen", "bow_pct": "bogen", "pierce": "pfeile", "arrow_save": "pfeile", "speed": "stiefel", "dodge_cd": "stiefel",
	"gather": "erz", "luck": "erz", "pet": "felle", "spell": "staff", "spell_pct": "staff", "mana": "essenz", "regen": "essenz",
	"cdr": "essenz", "mana_kill": "essenz", "spell_cost": "essenz", "spell_free": "staff"}

var sel := ""
var t := 0.0
var _nodes := {}   # id -> center
var _last_tap := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _layout() -> void:
	_nodes.clear()
	var bw := size.x / 3.0
	var top := 18.0
	var bottom := size.y - 22.0
	var rows := Talents.ROW_NEED.size()
	var bi := 0
	for b in Talents.BRANCHES:
		var per_row := {}
		for id in Talents.LIST:
			var d: Array = Talents.LIST[id]
			if d[0] != b:
				continue
			var r := int(d[1])
			if not per_row.has(r):
				per_row[r] = []
			per_row[r].append(id)
		for r in per_row:
			var ids: Array = per_row[r]
			for i in ids.size():
				var x := bw * bi + bw * (0.5 + (i - (ids.size() - 1) * 0.5) * 0.3)
				var y := lerpf(bottom - 26.0, top + 8.0, float(r) / float(rows - 1))
				_nodes[ids[i]] = Vector2(x, y)
		bi += 1


func _root(b: String) -> Vector2:
	var bi: int = Talents.BRANCHES.keys().find(b)
	var bw := size.x / 3.0
	return Vector2(bw * (bi + 0.5), size.y - 10.0)


func _draw() -> void:
	_layout()
	var font := Ui.body_font()
	var tf := Ui.title_font()
	var bw := size.x / 3.0
	var bi := 0
	var gates: Array = []
	for b in Talents.BRANCHES:
		var col: Color = BR_COL[b]
		# branch backdrop
		draw_rect(Rect2(bw * bi + 2, 0, bw - 4, size.y), Color(col.r, col.g, col.b, 0.05))
		var title := "%s · %d" % [Talents.BRANCHES[b], Talents.in_branch(b)]
		var tw := tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(tf, Vector2(bw * (bi + 0.5) - tw / 2.0, 11), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col.lightened(0.2))
		# row gates
		for r in range(1, Talents.ROW_NEED.size()):
			var rows := Talents.ROW_NEED.size()
			var y_below := lerpf(size.y - 22.0 - 26.0, 18.0 + 8.0, float(r - 1) / float(rows - 1))
			var y := y_below - 17.0
			var open := Talents.row_open(b, r)
			var c2 := Color(col.r, col.g, col.b, 0.35) if open else Color(0.4, 0.38, 0.36, 0.35)
			draw_dashed_line(Vector2(bw * bi + 10, y), Vector2(bw * (bi + 1) - 10, y), c2, 1.0, 3.0)
			if not open:
				var gt := "ab %d Punkten" % Talents.ROW_NEED[r]
				var gw := font.get_string_size(gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
				gates.append([Vector2(bw * (bi + 0.5) - gw / 2.0, y + 2.2), gt, gw])
		bi += 1
	# links: root -> row 0, row r -> nearest node of row r-1 in the same branch
	for id in _nodes:
		var d: Array = Talents.LIST[id]
		var b2: String = d[0]
		var p: Vector2 = _nodes[id]
		var from := _root(b2)
		var from_rank := 1
		if int(d[1]) > 0:
			var best := ""
			var bd := 1e9
			for id2 in _nodes:
				var d2: Array = Talents.LIST[id2]
				if d2[0] == b2 and int(d2[1]) == int(d[1]) - 1:
					var dd: float = absf((_nodes[id2] as Vector2).x - p.x)
					if dd < bd:
						bd = dd
						best = id2
			from = _nodes[best]
			from_rank = Talents.rank(best)
		var lit := Talents.rank(id) > 0 and from_rank > 0
		var c3: Color = BR_COL[b2]
		if lit:
			var pulse := 0.75 + 0.25 * sin(t * 3.0 + p.y * 0.05)
			draw_line(from, p, Color(c3.r, c3.g, c3.b, 0.35), 5.0, true)
			draw_line(from, p, c3.lightened(0.35) * pulse, 2.0, true)
		else:
			draw_line(from, p, Color(0.32, 0.3, 0.3, 0.9), 2.0, true)
	# roots
	for b3 in Talents.BRANCHES:
		var rp := _root(b3)
		draw_circle(rp, 6.0, Color(0.1, 0.09, 0.08))
		draw_arc(rp, 6.0, 0, TAU, 20, BR_COL[b3], 1.5, true)
	# nodes
	for id in _nodes:
		var d: Array = Talents.LIST[id]
		var p: Vector2 = _nodes[id]
		var rk := Talents.rank(id)
		var mx := int(d[5])
		var col: Color = BR_COL[d[0]]
		var can := Talents.can_learn(id)
		var open := Talents.row_open(d[0], int(d[1]))
		var r := 10.5 if mx > 1 else 12.0
		if rk > 0:
			var g := 0.5 + 0.5 * sin(t * 2.5 + p.x)
			draw_circle(p, r + 3.5, Color(col.r, col.g, col.b, 0.18 + 0.1 * g))
		draw_circle(p, r, Color(0.13, 0.12, 0.11) if rk == 0 else col.darkened(0.55))
		var ring := col if rk > 0 else (Ui.GOLD if can else Color(0.38, 0.36, 0.34))
		draw_arc(p, r, 0, TAU, 28, ring, 2.0 if rk >= mx else 1.3, true)
		# rank pips around the ring
		for i in mx:
			var a := -PI / 2.0 + (i - (mx - 1) * 0.5) * 0.42
			var pp := p + Vector2(cos(a), sin(a)) * (r + 0.5) + Vector2(0, -0.5)
			draw_circle(pp, 1.6, col.lightened(0.4) if i < rk else Color(0.25, 0.24, 0.23))
		var ik: String = ICON.get(str(d[3]), "essenz")
		var icol := Color(1, 1, 1, 1.0 if open else 0.35)
		Ui.draw_icon(self, ik, Rect2(p - Vector2(r, r) * 0.62, Vector2(r, r) * 1.24), icol)
		if id == sel:
			draw_arc(p, r + 4.5, t * 2.0, t * 2.0 + PI * 1.4, 18, Ui.GOLD, 1.4, true)
		var rt := "%d/%d" % [rk, mx]
		var rw := font.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		draw_string(font, p + Vector2(-rw / 2.0, r + 8.0), rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ui.GOLD if rk >= mx else Color(0.78, 0.75, 0.7))
	# locked-row labels on top of the links
	for g in gates:
		var gp: Vector2 = g[0]
		draw_rect(Rect2(gp + Vector2(-3, -5.5), Vector2(float(g[2]) + 6, 7)), Color(0.07, 0.065, 0.06, 0.92))
		draw_string(font, gp, str(g[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.72, 0.66, 0.58))


func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
	elif ev is InputEventScreenTouch and ev.pressed:
		pos = ev.position
	if pos.x < 0.0:
		return
	# touch and emulated mouse both arrive: ignore the double
	if Time.get_ticks_msec() - _last_tap < 120:
		return
	_last_tap = Time.get_ticks_msec()
	for id in _nodes:
		if (_nodes[id] as Vector2).distance_to(pos) < 15.0:
			accept_event()
			if id == sel:
				learned.emit(id)
			else:
				sel = id
				selected.emit(id)
			return
