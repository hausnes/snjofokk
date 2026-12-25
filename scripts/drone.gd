class_name Drone
extends Enemy
## Pakkedronen: svevar over hindringane, slepp kjempesnøballar og flyg sin veg.

@export var fly_speed := 60.0
@export var drop_interval := 2.3
@export var drops := 3

const HOVER_Y := 62.0  # avstand frå toppen av skjermen
const DROP_REACH := 55.0  # så langt til sida han klarer å sleppe
const FLIGHT_TIME := 1.1
const RELOAD_TIME := 0.8

var _drop_left := 1.3
var _time := 0.0


func _act(delta: float) -> void:
	_time += delta
	var top := target.screen_rect.position.y
	if drops > 0:
		# Sving litt fram og attende over nissen, så han er vanskelegare å treffe.
		var goal := Vector2(target.global_position.x + sin(_time * 1.6) * 45.0, top + HOVER_Y)
		velocity = ((goal - global_position) * 3.0).clampf(-fly_speed, fly_speed)
		if global_position.y > top + 20.0:
			_drop_left -= delta
		if _drop_left <= 0.0:
			_drop()
	else:
		velocity = Vector2.UP * fly_speed * 1.6
		if global_position.y < top - 30.0:
			queue_free()
	# Dronen flyg over alt, så han treng ikkje move_and_slide().
	position += velocity * delta

	var loaded := drops > 0 and _drop_left < drop_interval - RELOAD_TIME
	_sprite.frame = (0 if loaded else 2) + int(_time * 15.0) % 2


func _drop() -> void:
	drops -= 1
	_drop_left = drop_interval
	var x := clampf(target.global_position.x, global_position.x - DROP_REACH, global_position.x + DROP_REACH)
	bomb_thrown.emit(global_position + Vector2(0, 8), Vector2(x, target.global_position.y), FLIGHT_TIME)
