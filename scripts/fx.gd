class_name Fx
extends Node2D
## Floating combat text and particle bursts.

var texts: Array = []
var parts: Array = []
var bolts: Array = []
var marks: Array = []


## Telegraph circle on the ground (danger zone).
func mark(pos: Vector2, r: float, life: float, col: Color) -> void:
	Net.share_mark(pos, r, life, col)
	marks.append({"p": pos, "r": r, "t": 0.0, "life": life, "c": col})


func bolt(a: Vector2, b: Vector2, col: Color) -> void:
	bolts.append({"a": a, "b": b, "c": col, "t": 0.0, "seed": randi()})


func ring(pos: Vector2, r: float, col: Color, n: int) -> void:
	for i in n:
		var ang := TAU * i / n
		var v := Vector2.from_angle(ang)
		parts.append({"p": pos + v * r * 0.3, "v": v * r * 2.2, "c": col, "t": 0.0, "life": randf_range(0.35, 0.6)})
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	z_index = 50


func text(pos: Vector2, s: String, col: Color) -> void:
	texts.append({"p": pos, "s": s, "c": col, "t": 0.0})


func burst(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(30.0, 90.0)
		parts.append({"p": pos + Vector2(0, -4), "v": v, "c": col, "t": 0.0, "life": randf_range(0.3, 0.7)})


func puff(pos: Vector2) -> void:
	for i in 3:
		parts.append({"p": pos + Vector2(randf_range(-2, 2), 0), "v": Vector2(randf_range(-12, 12), randf_range(-10, -2)), "c": Color(0.85, 0.8, 0.7, 0.6), "t": 0.0, "life": randf_range(0.25, 0.4)})


func clear() -> void:
	texts.clear()
	parts.clear()
	bolts.clear()
	marks.clear()


func _process(delta: float) -> void:
	for tx in texts:
		tx["t"] += delta
		tx["p"] += Vector2(0, -18.0 * delta)
	texts = texts.filter(func(tx): return tx["t"] < 0.9)
	for pt in parts:
		pt["t"] += delta
		pt["p"] += pt["v"] * delta
		pt["v"] *= 0.9
	parts = parts.filter(func(pt): return pt["t"] < pt["life"])
	for mk in marks:
		mk["t"] += delta
	marks = marks.filter(func(mk): return mk["t"] < mk["life"])
	for bo in bolts:
		bo["t"] += delta
	bolts = bolts.filter(func(bo): return bo["t"] < 0.4)
	queue_redraw()


func _draw() -> void:
	for pt in parts:
		var a: float = 1.0 - pt["t"] / pt["life"]
		var c: Color = pt["c"]
		c.a = a
		draw_rect(Rect2(pt["p"] - Vector2(1, 1), Vector2(2, 2)), c)
	for tx in texts:
		var c2: Color = tx["c"]
		c2.a = clampf(1.5 - tx["t"] * 1.6, 0.0, 1.0)
		var s: String = tx["s"]
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var p: Vector2 = tx["p"] - Vector2(w / 2.0, 0)
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0, 0, 0, c2.a))
		draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c2)
