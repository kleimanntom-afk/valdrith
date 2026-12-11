class_name Pickup
extends Node2D

var main: Node
var kind := "gold"
var amount := 1
var t := 0.0
var delay := 0.35


func _process(delta: float) -> void:
	t += delta
	if t > delay and main.player.position.distance_to(position) < 11.0:
		if Items.is_gear(kind):
			Game.add_item(kind, amount, false)
			Game.toast.emit("Gefunden: %s (%s)" % [Items.item_name(kind), Items.describe(kind)], Color("a0e0ff"))
		else:
			Game.add_item(kind, amount)
		Game.play_sfx("pickup")
		if kind == "splitter":
			main.shard_collected()
		queue_free()
		return
	if t > 40.0 and kind != "splitter":
		queue_free()
	queue_redraw()


func _draw() -> void:
	var y := -absf(sin(t * 4.0)) * 2.0 - 2.0
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2(0, y), 0.0, Vector2.ONE)
	var k := Color("1a1424")
	match kind:
		"gold":
			draw_circle(Vector2.ZERO, 3.5, k)
			draw_circle(Vector2.ZERO, 2.6, Color("e8c040"))
			draw_rect(Rect2(-0.5, -1.5, 1, 3), Color("a07818"))
		"kraeuter":
			draw_circle(Vector2(-1.5, 0), 2.5, Color("2a6a22"))
			draw_circle(Vector2(1.5, -1), 2.5, Color("3e8e34"))
			draw_circle(Vector2(0, -3), 1.5, Color("60d0e8"))
		"trank":
			draw_rect(Rect2(-3, -2, 6, 6), k)
			draw_rect(Rect2(-2, -1, 4, 4), Color("e04050"))
			draw_rect(Rect2(-1, -5, 2, 3), Color("c8d0d8"))
		"pfeile":
			for i in 3:
				draw_line(Vector2(-4, 3 - i * 2), Vector2(4, -3 - i * 2 + 2), Color("c8a060"), 1.0)
			draw_line(Vector2(2, -3), Vector2(4, -3), Color("d0d8e0"), 2.0)
		"pilze":
			draw_rect(Rect2(-0.5, -1, 1, 4), Color("e8e0c8"))
			draw_rect(Rect2(-3, -3, 6, 2), Color("a03ad0"))
			draw_rect(Rect2(-2, -4, 4, 1), Color("a03ad0"))
			draw_rect(Rect2(-1, -3, 1, 1), Color.WHITE)
		"splitter":
			var pts := PackedVector2Array([Vector2(0, -8), Vector2(5, -1), Vector2(0, 6), Vector2(-5, -1)])
			draw_colored_polygon(pts, Color("60d0e8"))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 1.0)
			draw_circle(Vector2(0, -1), 8.0 + sin(t * 5.0) * 2.0, Color(0.4, 0.85, 1.0, 0.18))
		"felle":
			draw_rect(Rect2(-4, -3, 8, 6), k)
			draw_rect(Rect2(-3, -2, 6, 4), Color("9a7a5a"))
		_:
			if Items.is_gear(kind):
				var glow := 0.5 + 0.5 * sin(t * 6.0)
				draw_circle(Vector2.ZERO, 7.0, Color(0.6, 0.85, 1.0, 0.15 + glow * 0.15))
				draw_rect(Rect2(-4, -4, 8, 8), k)
				draw_rect(Rect2(-3, -3, 6, 6), Color("8ab0d8"))
				draw_rect(Rect2(-1, -2, 2, 4), Color("e8f0ff"))
			else:
				draw_circle(Vector2.ZERO, 3.0, Color("e8c040"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
