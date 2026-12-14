class_name Projectile
extends Node2D

var main: Node
var kind := "arrow"
var vel := Vector2.ZERO
var dmg := 1.0
var team := "player"
var skill := ""
var life := 1.6
var t := 0.0
var proc := ""
var proc_chance := 0.0
var hit_list: Array = []


func _ready() -> void:
	if kind == "frostlanze":
		life = 1.1
	if kind == "fireball" or kind == "orb":
		var l := PointLight2D.new()
		l.texture = Art.light_tex()
		l.texture_scale = 1.0 if kind == "fireball" else 0.6
		l.color = Color(1.0, 0.55, 0.2) if kind == "fireball" else Color(0.5, 0.9, 1.0)
		add_child(l)


func _process(delta: float) -> void:
	t += delta
	life -= delta
	position += vel * delta
	if life <= 0.0:
		queue_free()
		return
	if main.world.blocks_shot(position):
		_impact()
		return
	if team == "player":
		for e in main.combat_targets():
			if hit_list.has(e):
				continue
			if position.distance_to(e.position + Vector2(0, -3)) < e.radius + 4.0:
				e.take_hit(dmg, vel.normalized() * 90.0)
				if skill != "":
					Game.use_skill(skill)
				_on_hit(e)
				if kind == "frostlanze" or kind == "arrow_pierce":
					hit_list.append(e)
					if hit_list.size() >= (4 if kind == "frostlanze" else (99 if has_meta("pierce_all") else 2)):
						_impact(e)
						return
					continue
				_impact(e)
				return
	elif team == "enemy":
		var p: Player = main.player
		if position.distance_to(p.position + Vector2(0, -3)) < p.radius + 3.0:
			p.take_damage(dmg, vel, str(MonsterAI.PROJ_ELEM.get(kind, "")))
			if kind == "ice" or kind == "schnee" or kind == "sand":
				p.slow_t = maxf(p.slow_t, 1.2)
			if kind == "binde":
				p.slow_t = maxf(p.slow_t, 1.6)
			_impact()
			return
	queue_redraw()


func _on_hit(e: Node) -> void:
	if not is_instance_valid(e):
		return
	match kind:
		"arrow_fire":
			e.apply_status("fire", dmg)
		"arrow_poison":
			e.apply_status("poison", dmg)
		"arrow_frost", "frostlanze":
			e.apply_status("frost", dmg)
	if proc != "" and randf() < proc_chance:
		main.cast_spell(proc, position, vel.normalized(), Game.spell_damage() * 0.75, true)


func _impact(direct_hit: Node = null) -> void:
	if kind == "fireball":
		Game.play_sfx("explode")
		main.fx.burst(position, Color("ff9a30"), 16)
		main.shake(2.0)
		for e in main.combat_targets():
			if e != direct_hit and e.position.distance_to(position) < 22.0:
				e.take_hit(dmg * 0.5, (e.position - position).normalized() * 80.0)
	elif kind == "frostlanze" or kind == "arrow_frost":
		main.fx.burst(position, Color("a0e0ff"), 10)
	elif kind == "arrow_fire":
		main.fx.burst(position, Color("ff9a30"), 8)
	elif kind == "bone":
		main.fx.burst(position, Color("e8e0c8"), 4)
	elif kind == "poison" or kind == "orb":
		main.fx.burst(position, Color("90e060") if kind == "poison" else Color("a0f0ff"), 5)
	queue_free()


func _draw() -> void:
	match kind:
		"arrow":
			var d := vel.normalized()
			draw_line(-d * 6.0, d * 5.0, Color("1a1424"), 2.5)
			draw_line(-d * 6.0, d * 5.0, Color("c8a060"), 1.0)
			draw_line(d * 3.0, d * 6.0, Color("d0d8e0"), 2.0)
			draw_line(-d * 6.0 + d.orthogonal() * 2.0, -d * 4.0, Color("f0f0f0"), 1.0)
			draw_line(-d * 6.0 - d.orthogonal() * 2.0, -d * 4.0, Color("f0f0f0"), 1.0)
		"fireball":
			var r := 4.0 + sin(t * 30.0) * 0.8
			draw_circle(-vel.normalized() * 4.0, r * 0.7, Color(1, 0.4, 0.1, 0.4))
			draw_circle(Vector2.ZERO, r, Color("e86a20"))
			draw_circle(Vector2.ZERO, r * 0.6, Color("ffd040"))
			draw_circle(Vector2.ZERO, r * 0.25, Color.WHITE)
		"poison":
			draw_circle(Vector2.ZERO, 3.5, Color("1a1424"))
			draw_circle(Vector2.ZERO, 2.6, Color("90e060"))
			draw_circle(Vector2(-0.8, -0.8), 1.0, Color("e0ffc0"))
		"orb":
			draw_circle(Vector2.ZERO, 5.0, Color(0.6, 0.95, 1.0, 0.25))
			draw_circle(Vector2.ZERO, 2.5, Color("a0f0ff"))
		"bone":
			draw_set_transform(Vector2.ZERO, t * 14.0, Vector2.ONE)
			draw_rect(Rect2(-4, -1, 8, 2), Color("e8e0c8"))
			draw_circle(Vector2(-4, 0), 1.6, Color("e8e0c8"))
			draw_circle(Vector2(4, 0), 1.6, Color("e8e0c8"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
