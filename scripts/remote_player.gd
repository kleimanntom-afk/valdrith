class_name RemotePlayer
extends Entity
## A co-op partner as seen on this machine. Moves to the positions it reports.

var peer_id := 0
var pname := ""
var equip := {}
var facing := Vector2.DOWN
var swing_t := 0.0
var target := Vector2.ZERO
var hp_ratio := 1.0
var mounted := false
var sailing := false


func _ready() -> void:
	radius = 5.0
	tex = Art.sprite("hero_down")


func _process(delta: float) -> void:
	var mv := target - position
	if mv.length() > 120.0:
		position = target
	else:
		position = position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
	if absf(mv.x) > 0.5:
		flip = mv.x < 0.0


## Partners take monster damage on their own machine.
func take_damage(_d: float, _dir: Vector2) -> void:
	pass


func _draw() -> void:
	draw_sprite()
