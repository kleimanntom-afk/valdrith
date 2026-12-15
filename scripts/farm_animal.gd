class_name FarmAnimal
extends Entity
## A farm animal that ambles around its pen. Data lives in Farm.data()["animals"][idx].

var kind := "huhn"
var idx := 0
var pen := Rect2i()
var t := 0.0
var _goal := Vector2.ZERO
var _wait := 0.0
var moving := false


func setup(k: String, i: int, p: Rect2i) -> void:
	kind = k
	idx = i
	pen = p
	radius = 3.0 if k == "huhn" else 5.0
	hp = 10.0
	max_hp = 10.0
	position = Vector2((p.position.x + 0.5 + randf() * (p.size.x - 1)) * 16.0, (p.position.y + 0.5 + randf() * (p.size.y - 1)) * 16.0)
	_wait = randf() * 3.0


func info() -> Dictionary:
	var arr: Array = Farm.data()["animals"]
	return arr[idx] if idx < arr.size() else {}


func _process(delta: float) -> void:
	t += delta
	moving = false
	if _goal == Vector2.ZERO:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = randf_range(1.5, 5.0) if kind == "huhn" else randf_range(3.0, 9.0)
		_goal = Vector2((pen.position.x + 0.5 + randf() * (pen.size.x - 1)) * 16.0, (pen.position.y + 0.5 + randf() * (pen.size.y - 1)) * 16.0)
	var to := _goal - position
	if to.length() < 2.0:
		_goal = Vector2.ZERO
		return
	var spd := 22.0 if kind == "huhn" else 12.0
	if move(to.normalized() * spd * delta):
		_goal = Vector2.ZERO
	moving = true
	flip = to.x < 0.0
	bob = -absf(sin(t * 10.0)) * 1.0


func near(p: Vector2) -> bool:
	return p.distance_to(position) < 20.0
