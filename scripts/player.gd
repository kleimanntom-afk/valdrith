class_name Player
extends Entity

var facing := Vector2.DOWN
var speed := 78.0
var attack_cd := 0.0
var swing_t := 0.0
var invuln := 0.0
var walk_t := 0.0
var tex_down: Texture2D
var tex_up: Texture2D
var tex_side: Texture2D
var special_cd := {}
var dash_t := 0.0
## dodge roll: short burst of movement, invulnerable while rolling
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.DOWN
var dash_dir := Vector2.ZERO
var dash_hit: Array = []
var mounted := false


func set_mounted(on: bool) -> void:
	if on == mounted:
		return
	mounted = on
	Game.mount_mult = (1.65 + Game.skills["tierkunde"] / 400.0) if on else 1.0
	main.fx.puff(position + Vector2(0, 4))
	main.fx.puff(position + Vector2(4, 2))
	Game.play_sfx("select", 0.0)
	if on:
		Game.toast.emit("Du steigst auf deinen Reitwolf.", Color("d0e0ff"))


var sailing := false


func set_sailing(on: bool) -> void:
	sailing = on
	naval = on
	if on and mounted:
		set_mounted(false)
	Game.mount_mult = (1.45 + Game.skills["tierkunde"] / 1000.0) if on else 1.0
	main.fx.puff(position + Vector2(0, 4))
	Game.play_sfx("select", 0.0)


func _ready() -> void:
	radius = 5.0
	tex_down = Art.sprite("hero_down")
	tex_up = Art.sprite("hero_up")
	tex_side = Art.sprite("hero_side")
	tex = tex_down


var _look_key := ""

const ARMOR_COLORS := {"lederwams": Color("8a5a2a"), "nietenleder": Color("6a4a2a"), "kettenhemd": Color("8a94a4"), "schuppenpanzer": Color("7a8a7a"), "plattenruestung": Color("d0d8e4"), "robe": Color("4a2a6a"), "schattenplatte": Color("3a2a4a")}
const HELM_COLORS := {"lederkappe": Color("6a4020"), "eisenhelm": Color("a0a8b8"), "visierhelm": Color("c0c8d8"), "kapuze": Color("3a3a4a"), "knochenkrone": Color("e8e0c8")}


func _update_look() -> void:
	var key := str(Game.equip.get("ruestung", "")) + "|" + str(Game.equip.get("helm", ""))
	if key == _look_key:
		return
	_look_key = key
	var ov := {}
	var arm: String = Items.base_of(str(Game.equip.get("ruestung", "")))
	if ARMOR_COLORS.has(arm):
		ov["u"] = ARMOR_COLORS[arm]
	var helm: String = Items.base_of(str(Game.equip.get("helm", "")))
	if HELM_COLORS.has(helm):
		ov["h"] = HELM_COLORS[helm]
	tex_down = Art.sprite("hero_down", ov)
	tex_up = Art.sprite("hero_up", ov)
	tex_side = Art.sprite("hero_side", ov)


## elemental damage over time on the hero (fire = burn, poison = poison)
var laststand_cd := 0.0
var burn_t := 0.0
var burn_dps := 0.0
var poison_t := 0.0
var poison_dps := 0.0
var _elem_tick := 0.0
const ELEM_NAMES := {"fire": "Brennt!", "frost": "Unterkühlt!", "poison": "Vergiftet!", "shadow": "Mana entzogen!"}


func _elem_process(delta: float) -> void:
	laststand_cd = maxf(0.0, laststand_cd - delta)
	burn_t = maxf(0.0, burn_t - delta)
	poison_t = maxf(0.0, poison_t - delta)
	if burn_t <= 0.0 and poison_t <= 0.0:
		return
	_elem_tick -= delta
	if _elem_tick > 0.0:
		return
	_elem_tick = 0.5
	var dmg := (burn_dps if burn_t > 0.0 else 0.0) * 0.5 + (poison_dps if poison_t > 0.0 else 0.0) * 0.5
	if dmg <= 0.0 or Game.hp <= 0.0 or Game.flags.has("debug_god"):
		return
	Game.hp -= dmg
	main.fx.burst(position, Color("ff9a40") if burn_t > 0.0 else Color("90e060"), 3)
	main.fx.text(position + Vector2(0, -16), "-%d" % maxi(1, roundi(dmg)), Color("ffa060") if burn_t > 0.0 else Color("a0e070"))
	if Game.hp <= 0.0:
		main.player_died()


func _process(delta: float) -> void:
	tick_common(delta)
	_elem_process(delta)
	_update_look()
	attack_cd = maxf(0.0, attack_cd - delta)
	for k in special_cd.keys():
		special_cd[k] = maxf(0.0, float(special_cd[k]) - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	if dodge_t > 0.0:
		dodge_t -= delta
		move(dodge_dir * 250.0 * delta)
		invuln = maxf(invuln, 0.08)
		if int(dodge_t * 40.0) % 3 == 0:
			main.fx.puff(position + Vector2(0, 4))
		queue_redraw()
		return
	if dash_t > 0.0:
		dash_t -= delta
		move(dash_dir * 260.0 * delta)
		for e in main.combat_targets():
			if not dash_hit.has(e) and e.position.distance_to(position) < 14.0 + e.radius:
				dash_hit.append(e)
				e.take_hit(Game.sword_damage() * 1.6, dash_dir * 200.0, true)
		invuln = maxf(invuln, 0.1)
		queue_redraw()
		return
	swing_t = maxf(0.0, swing_t - delta)
	invuln = maxf(0.0, invuln - delta)
	var inp: Vector2 = main.get_move_input()
	if inp.length() > 0.15:
		if swing_t <= 0.0:
			facing = inp.normalized()
		var prev := sin(walk_t)
		walk_t += delta * 10.0
		bob = -absf(sin(walk_t)) * 1.5
		if signf(prev) != signf(sin(walk_t)):
			main.fx.puff(position + Vector2(0, 4))
	else:
		bob = 0.0
	move((inp * Game.move_speed() * (0.55 if swing_t > 0.0 else 1.0) + knock) * delta)
	# sprite orientation
	if absf(facing.x) > absf(facing.y):
		tex = tex_side
		flip = facing.x < 0.0
	else:
		tex = tex_up if facing.y < 0.0 else tex_down
		flip = false
	Game.tick_buffs(delta)
	# regeneration
	Game.mana = minf(Game.max_mana(), Game.mana + (0.9 + Game.skills["magie"] * 0.02 + Game.gear_stat("regen")) * delta * (1.25 if Shrines.is_on("aether") else 1.0))
	Game.hp = minf(Game.max_hp(), Game.hp + (1.75 if Shrines.is_on("gaia") else 0.25) * delta)
	queue_redraw()


func attack() -> void:
	if attack_cd > 0.0:
		return
	attack_cd = 0.32
	swing_t = 0.18
	Game.play_sfx("swing")
	var center := position + facing * 11.0
	var hit_any := false
	for e in main.combat_targets():
		if e.position.distance_to(center) < 13.0 + e.radius:
			var dmg := Game.sword_damage()
			var crit: bool = randf() < Game.crit_chance()
			if crit:
				dmg *= 1.8
			e.take_hit(dmg, facing * 140.0, crit)
			hit_any = true
			var lch := Game.gear_stat("leech") + (0.02 if Shrines.is_on("umbra") else 0.0)
			if lch > 0.0:
				Game.hp = minf(Game.max_hp(), Game.hp + dmg * lch)
	if hit_any:
		var wid: String = Game.equip.get("waffe", "")
		if wid != "" and randf() < Items.proc_chance(wid):
			main.cast_spell(str(Items.def(wid)["proc"]), position, facing, Game.spell_damage() * 0.75, true)
		Game.use_skill("schwert")
		main.shake(1.5)
		main.hitstop(0.045)
	else:
		main.hit_tile(center)


func shoot() -> void:
	if attack_cd > 0.0:
		return
	var ammo := Game.current_arrow()
	if int(Game.inv.get(ammo, 0)) <= 0:
		Game.toast.emit("Keine Pfeile! Schnitze welche an der Werkbank.", Color("ff9070"))
		attack_cd = 0.4
		return
	if not (Mastery.on("bogen") and randf() < 0.25) and not randf() < Talents.bonus("arrow_save"):
		Game.inv[ammo] = int(Game.inv[ammo]) - 1
	attack_cd = 0.42
	Game.play_sfx("arrow")
	var ad: Array = Game.ARROWS[ammo]
	var kind := "arrow" if ad[1] == "" else "arrow_" + str(ad[1])
	var pr: Projectile = main.spawn_projectile(kind, position + facing * 6.0, facing * (190.0 + Game.skills["bogen"] * 1.5),
			Game.bow_damage() * float(ad[2]), "player", "bogen")
	if kind == "arrow" and randf() < Talents.bonus("pierce"):
		pr.kind = "arrow_pierce"
	var bid: String = Game.equip.get("bogen", "")
	if bid != "" and Items.def(bid).has("proc"):
		pr.proc = str(Items.def(bid)["proc"])
		pr.proc_chance = Items.proc_chance(bid)


func cast() -> void:
	if attack_cd > 0.0:
		return
	if not Game.flags.get("feuerball", false):
		Game.toast.emit("Du kennst noch keinen Zauber. Sprich mit Ysara.", Color("c0a0ff"))
		attack_cd = 0.4
		return
	var sp := Game.current_spell()
	var cost := Game.spell_cost_of(sp)
	if Game.mana < cost:
		Game.toast.emit("Nicht genug Mana.", Color("8090ff"))
		attack_cd = 0.4
		return
	if randf() < Talents.bonus("spell_free"):
		main.fx.text(position + Vector2(0, -22), "Zauberecho!", Color("c0a0ff"))
	else:
		Game.mana -= cost
	attack_cd = 0.55 if sp != "feuersturm" else 0.9
	Game.use_skill("magie")
	main.cast_spell(sp, position, facing, Game.spell_damage(), false)


## Skill-unlocked special attack (see Game.SPECIALS).
func special() -> void:
	Game.special_mult = 1.0 + Talents.bonus("special_dmg")
	_special_inner()
	Game.special_mult = 1.0


func _special_inner() -> void:
	var id := Game.current_special()
	if id == "":
		Game.toast.emit("Noch keine Spezialattacke. Ab Schwertkampf, Bogen 20 oder Magie 35.", Color("d0d0d0"))
		return
	if float(special_cd.get(id, 0.0)) > 0.0:
		Game.toast.emit("%s lädt noch (%ds)." % [Game.SPECIALS[id]["name"], ceili(special_cd[id])], Color("d0d0d0"))
		return
	var d: Dictionary = Game.SPECIALS[id]
	special_cd[id] = float(d["cd"]) * (1.0 - minf(0.4, Game.gear_stat("cdr"))) * (0.85 if Shrines.is_on("tempus") else 1.0)
	attack_cd = 0.4
	main.fx.text(position + Vector2(0, -22), str(d["name"]), Color("ffe080"))
	match id:
		"wirbel":
			swing_t = 0.3
			Game.play_sfx("swing", 0.0)
			main.fx.ring(position, 22.0, Color("e0e8ff"), 24)
			for e in main.combat_targets():
				if e.position.distance_to(position) < 30.0 + e.radius:
					e.take_hit(Game.sword_damage() * 1.3, (e.position - position).normalized() * 180.0)
			Game.use_skill("schwert")
			main.shake(2.5)
			main.view.on_action("spin")
		"sturm":
			dash_t = 0.28
			dash_dir = facing
			dash_hit = []
			Game.play_sfx("swing", 0.0)
			Game.use_skill("schwert")
			main.view.on_action("dash")
		"hinrichtung":
			swing_t = 0.25
			Game.play_sfx("explode", 0.2)
			var center := position + facing * 12.0
			for e in main.combat_targets():
				if e.position.distance_to(center) < 16.0 + e.radius:
					e.take_hit(Game.sword_damage() * 3.0, facing * 250.0, true)
					if is_instance_valid(e):
						e.apply_status("frost", 1.0)
			main.fx.burst(center, Color("ffd060"), 18)
			main.shake(5.0)
			main.hitstop(0.08)
			Game.use_skill("schwert")
			main.view.on_action("heavy")
		"faecher", "durchschuss", "pfeilhagel":
			var ammo := Game.current_arrow()
			if int(Game.inv.get(ammo, 0)) <= 0:
				special_cd[id] = 0.0
				Game.toast.emit("Keine Pfeile!", Color("ff9070"))
				return
			Game.inv[ammo] = int(Game.inv[ammo]) - 1
			Game.play_sfx("arrow", 0.0)
			Game.use_skill("bogen")
			main.view.on_action("shoot")
			var spd: float = 190.0 + Game.skills["bogen"] * 1.5
			if id == "faecher":
				for i in 5:
					var dv := facing.rotated((i - 2) * 0.18)
					main.spawn_projectile("arrow", position + dv * 6.0, dv * spd, Game.bow_damage(), "player", "")
			elif id == "durchschuss":
				var pr: Projectile = main.spawn_projectile("arrow_pierce", position + facing * 6.0, facing * spd * 1.3, Game.bow_damage() * 2.5, "player", "")
				pr.hit_list = []
				pr.set_meta("pierce_all", true)
			else:
				var target := position + facing * 70.0
				main.fx.ring(target, 30.0, Color("e0d0a0"), 30)
				for k in 3:
					await get_tree().create_timer(0.18).timeout
					if not is_instance_valid(self):
						return
					for i in 6:
						var off := Vector2(randf_range(-30, 30), randf_range(-30, 30))
						main.fx.burst(target + off, Color("d8c8a0"), 3)
					for e in main.combat_targets():
						if e.position.distance_to(target) < 38.0:
							e.take_hit(Game.bow_damage() * 0.9, Vector2.ZERO)
		"arkan":
			if Game.mana < Game.spell_cost() * 1.5:
				special_cd[id] = 0.0
				Game.toast.emit("Nicht genug Mana.", Color("8090ff"))
				return
			Game.mana -= Game.spell_cost() * 1.5
			Game.play_sfx("fireball", 0.2)
			main.fx.ring(position, 40.0, Color("a080ff"), 36)
			for e in main.combat_targets():
				if e.position.distance_to(position) < 50.0:
					e.take_hit(Game.spell_damage() * 0.8, (e.position - position).normalized() * 320.0)
					if is_instance_valid(e):
						e.apply_status("frost", 1.0)
			Game.use_skill("magie")
			main.view.on_action("cast")
		"manaschild":
			Game.buffs["manaschild"] = 8.0
			Game.play_sfx("skill", 0.0)
			main.fx.ring(position, 16.0, Color("80b0ff"), 24)
			Game.use_skill("magie")
			main.view.on_action("cast")


func drink() -> void:
	if Game.inv["trank"] <= 0 and int(Game.inv.get("trank_klein", 0)) > 0:
		var before := Game.hp
		var msg := Game.use_item("trank_klein")
		if Game.hp > before:
			main.fx.text(position + Vector2(0, -16), "+%d" % roundi(Game.hp - before), Color("60ff80"))
			main.fx.burst(position, Color("60ff80"), 8)
		else:
			Game.toast.emit(msg, Color("d0d0d0"))
		return
	if Game.inv["trank"] <= 0:
		Game.toast.emit("Keine Heiltränke.", Color("ff9070"))
		return
	if Game.hp >= Game.max_hp() - 0.5:
		Game.toast.emit("Du bist unverletzt.", Color("d0d0d0"))
		return
	Game.inv["trank"] -= 1
	var heal := Game.potion_heal()
	Game.hp = minf(Game.max_hp(), Game.hp + heal)
	Game.use_skill("heilkunde")
	Game.play_sfx("pickup")
	main.fx.text(position + Vector2(0, -16), "+%d" % roundi(heal), Color("60ff80"))
	main.fx.burst(position, Color("60ff80"), 10)


func dodge() -> void:
	if dodge_cd > 0.0 or dodge_t > 0.0 or dash_t > 0.0 or sailing or Game.hp <= 0.0:
		return
	var inp: Vector2 = main.get_move_input()
	dodge_dir = inp.normalized() if inp.length() > 0.15 else facing.normalized()
	if dodge_dir == Vector2.ZERO:
		dodge_dir = Vector2.DOWN
	facing = dodge_dir
	dodge_t = 0.26
	dodge_cd = (0.85 if not Mastery.on("parieren") else 0.6) * (1.0 - minf(0.5, Talents.bonus("dodge_cd")))
	swing_t = 0.0
	knock = Vector2.ZERO
	Game.play_sfx("arrow", 0.0)
	main.view.on_action("dodge")
	Chronik.count("dodges")


func take_damage(d: float, dir: Vector2, elem := "") -> void:
	if invuln > 0.0 or Game.hp <= 0.0:
		return
	if main.duel.is_empty() and SafeZone.safe_at(main, position):
		return
	var res := Game.resist(elem) if elem != "" else 0.0
	var dmg := Game.damage_taken(d) * (1.0 - res)
	if elem != "":
		var k := 1.0 - res
		match elem:
			"fire":
				burn_t = maxf(burn_t, 3.0 * k)
				burn_dps = maxf(burn_dps if burn_t > 0.0 else 0.0, d * 0.22 * k)
			"poison":
				poison_t = maxf(poison_t, 5.0 * k)
				poison_dps = maxf(poison_dps if poison_t > 0.0 else 0.0, d * 0.15 * k)
			"frost":
				slow_t = maxf(slow_t, 1.8 * k)
			"shadow":
				Game.mana = maxf(0.0, Game.mana - d * 0.6 * k)
		if k > 0.05 and randf() < 0.5:
			main.fx.text(position + Vector2(0, -26), ELEM_NAMES.get(elem, ""), {"fire": Color("ff9a40"), "frost": Color("a0e0ff"), "poison": Color("90e060"), "shadow": Color("c090ff")}.get(elem, Color.WHITE))
	if Game.equip.has("schild"):
		Game.use_skill("parieren")
		if randf() < Game.block_chance():
			dmg *= 0.2
			main.fx.text(position + Vector2(0, -24), "Pariert!", Color("a0d0ff"))
			Game.play_sfx("hit", 0.3)
	if Game.hp - dmg <= 0.0 and Talents.bonus("laststand") > 0.0 and laststand_cd <= 0.0:
		dmg = Game.hp - 1.0
		laststand_cd = 60.0
		invuln = 1.5
		main.fx.text(position + Vector2(0, -28), "Unbeugsam!", Color("ffd060"))
	if Game.flags.has("debug_god"):
		dmg = 0.0
	Game.hp -= dmg
	if mounted and randf() < 0.35:
		set_mounted(false)
		Game.toast.emit("Du wirst abgeworfen!", Color("ffb080"))
	invuln = 0.9
	flash = 0.2
	knock = dir.normalized() * 160.0
	Game.play_sfx("hurt")
	Game.use_skill("zaehigkeit")
	main.fx.text(position + Vector2(0, -16), "-%d" % roundi(dmg), Color("ff6060"))
	main.shake(3.0)
	if Game.hp <= 0.0:
		main.player_died()


func _draw() -> void:
	var col := Color.WHITE
	if invuln > 0.0 and int(invuln * 20.0) % 2 == 0:
		col = Color(1, 1, 1, 0.4)
	var behind := facing.y < -0.5
	if behind and swing_t > 0.0:
		_draw_sword()
	if swing_t > 0.0:
		draw_set_transform(facing * 2.0, 0.0, Vector2.ONE)
	draw_sprite(col)
	if not behind and swing_t > 0.0:
		_draw_sword()


func _draw_sword() -> void:
	var p := 1.0 - swing_t / 0.18
	var ang := facing.angle() + lerpf(-1.3, 1.3, p)
	var dir := Vector2.from_angle(ang)
	var o := Vector2(0, -4) + dir * 3.0
	draw_line(o, o + dir * 15.0, Color("1a1424"), 3.0)
	draw_line(o, o + dir * 14.0, Color("e0e8f0"), 1.5)
	draw_line(o - dir.orthogonal() * 3.0, o + dir.orthogonal() * 3.0, Color("e8c040"), 2.0)
	# swoosh
	for i in 4:
		var a2 := ang - 0.25 * (i + 1)
		var d2 := Vector2.from_angle(a2)
		draw_line(o + d2 * 8.0, o + d2 * 15.0, Color(1, 1, 1, 0.25 - i * 0.05), 2.0)
