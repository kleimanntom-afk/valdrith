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
## moves on open water only (ships, sea monster, hero while sailing)
var naval := false
var shadow := true
## status effects (frost slow, burn/poison damage over time)
var slow_t := 0.0
var dot_t := 0.0
var dot_dps := 0.0
var dot_tick := 0.0
var dot_col := Color.WHITE
## co-op: a client-side copy of a monster that the host simulates
var mirror := false
var net_pos := Vector2.ZERO


func apply_status(kind: String, power: float) -> void:
	if mirror:
		Net.send_status(self, kind, power)
		return
	match kind:
		"frost":
			slow_t = maxf(slow_t, 2.5)
		"fire":
			dot_t = 3.0
			dot_dps = maxf(dot_dps if dot_t > 0.0 else 0.0, power * 0.25)
			dot_col = Color("ff9a40")
		"poison":
			dot_t = 5.0
			dot_dps = maxf(dot_dps if dot_t > 0.0 else 0.0, power * 0.22)
			dot_col = Color("90e060")


func move(v: Vector2) -> bool:
	## Moves with tile collision; returns true if fully blocked on some axis.
	var hit := false
	if slow_t > 0.0:
		v *= 0.45
	var keep_out := (self is Enemy and not (self is Companion)) or self is Boss
	if keep_out and SafeZone.safe_at(main, position):
		keep_out = false
	if v.x != 0.0:
		var np := position + Vector2(v.x, 0)
		if keep_out and SafeZone.safe_at(main, np):
			hit = true
		elif not (main.world.blocked_naval(np, radius) if naval else main.world.blocked(np, radius)):
			position = np
		else:
			hit = true
	if v.y != 0.0:
		var np2 := position + Vector2(0, v.y)
		if keep_out and SafeZone.safe_at(main, np2):
			hit = true
		elif not (main.world.blocked_naval(np2, radius) if naval else main.world.blocked(np2, radius)):
			position = np2
		else:
			hit = true
	return hit


## Mirrors glide to the position the host reports.
func mirror_move(delta: float) -> void:
	var mv := net_pos - position
	if mv.length() > 64.0:
		position = net_pos
	else:
		position = position.lerp(net_pos, clampf(delta * 12.0, 0.0, 1.0))
	if absf(mv.x) > 0.5:
		flip = mv.x < 0.0


func tick_common(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
	slow_t = maxf(0.0, slow_t - delta)
	if dot_t > 0.0:
		dot_t -= delta
		dot_tick -= delta
		if dot_tick <= 0.0:
			dot_tick = 0.5
			if main and main.fx:
				main.fx.burst(position, dot_col, 3)
			if has_method("take_hit"):
				call("take_hit", dot_dps * 0.5, Vector2.ZERO)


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
