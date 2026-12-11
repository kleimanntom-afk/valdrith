class_name Entity
extends Node2D
## Base for everything that moves on the map.

var main: Node
var radius := 5.0
var hp := 10.0
var max_hp := 10.0
var flash := 0.0
var knock := Vector2.ZERO
var tex: Texture2D
var flip := false
var bob := 0.0
var draw_scale := 1.0
var shadow := true


func move(v: Vector2) -> bool:
	## Moves with tile collision; returns true if fully blocked on some axis.
	var hit := false
	if v.x != 0.0:
		var np := position + Vector2(v.x, 0)
		if not main.world.blocked(np, radius):
			position = np
		else:
			hit = true
	if v.y != 0.0:
		var np2 := position + Vector2(0, v.y)
		if not main.world.blocked(np2, radius):
			position = np2
		else:
			hit = true
	return hit


func tick_common(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)


func draw_sprite(modulate_col := Color.WHITE) -> void:
	if shadow:
		draw_set_transform(Vector2(0, 4 * draw_scale), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 5.0 * draw_scale, Color(0, 0, 0, 0.3))
	if tex == null:
		return
	var col := modulate_col
	if flash > 0.0:
		col = Color(3.0, 3.0, 3.0, col.a)
	var squash := 1.0 - bob * 0.03
	var sc := Vector2((-draw_scale if flip else draw_scale) / sqrt(squash), draw_scale * squash)
	draw_set_transform(Vector2(0, bob), 0.0, sc)
	draw_texture(tex, Vector2(-8, -12), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
