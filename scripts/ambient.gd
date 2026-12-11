class_name Ambient
extends Node2D
## Atmospheric particles (pollen, fireflies, fog, dust) drawn above the world.
## Lives on its own CanvasLayer so the day/night tint does not darken glowing particles.

var main: Node
var parts: Array = []
var mode := "day"
var t := 0.0


func set_mode(m: String) -> void:
	if m != mode:
		mode = m
		parts.clear()


func _process(delta: float) -> void:
	t += delta
	var vr: Rect2 = main.world.view_rect
	var target: int = {"day": 22, "night": 30, "moor": 30, "dungeon": 34}.get(mode, 20)
	while parts.size() < target:
		parts.append(_spawn(vr, parts.size() < target / 2 and t < 0.2))
	for p in parts:
		p["life"] -= delta
		p["pos"] += p["vel"] * delta
		if p["kind"] == "firefly":
			p["vel"] = (p["vel"] + Vector2(randf_range(-30, 30), randf_range(-30, 30)) * delta).limit_length(14.0)
	parts = parts.filter(func(p): return p["life"] > 0.0 and vr.grow(40).has_point(p["pos"]))
	queue_redraw()


func _spawn(vr: Rect2, _initial: bool) -> Dictionary:
	var pos := Vector2(randf_range(vr.position.x, vr.end.x), randf_range(vr.position.y, vr.end.y))
	var kind := "pollen"
	var vel := Vector2(randf_range(4, 12), randf_range(-3, 3))
	match mode:
		"night":
			kind = "firefly"
			vel = Vector2.from_angle(randf() * TAU) * 6.0
		"moor":
			kind = "fog" if randf() < 0.3 else "firefly"
			vel = Vector2(randf_range(3, 8), 0) if kind == "fog" else Vector2.from_angle(randf() * TAU) * 6.0
		"dungeon":
			kind = "dust"
			vel = Vector2(randf_range(-3, 3), randf_range(-4, 1))
	return {"pos": pos, "vel": vel, "kind": kind, "life": randf_range(4.0, 9.0), "max": 9.0, "seed": randf() * TAU}


func _draw() -> void:
	for p in parts:
		var fade := clampf(p["life"], 0.0, 1.0) * clampf((p["max"] - p["life"]) * 0.0 + 1.0, 0.0, 1.0)
		var pos: Vector2 = p["pos"]
		match p["kind"]:
			"pollen":
				draw_rect(Rect2(pos, Vector2(1, 1)), Color(1.0, 0.97, 0.75, 0.55 * fade))
			"firefly":
				var blink := 0.5 + 0.5 * sin(t * 3.0 + p["seed"])
				draw_circle(pos, 4.0, Color(0.8, 1.0, 0.4, 0.12 * blink * fade))
				draw_circle(pos, 1.2, Color(0.95, 1.0, 0.6, 0.9 * blink * fade))
			"fog":
				draw_circle(pos, 26.0, Color(0.8, 0.95, 0.85, 0.05 * fade))
				draw_circle(pos + Vector2(14, 4), 18.0, Color(0.8, 0.95, 0.85, 0.04 * fade))
			"dust":
				draw_rect(Rect2(pos, Vector2(1, 1)), Color(0.85, 0.8, 0.7, 0.35 * fade))
