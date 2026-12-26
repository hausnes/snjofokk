class_name Seller
extends Enemy
## Reklameseljaren: går mot nissen og kastar tilbodslappar.

@export var walk_speed := 26.0
@export var throw_interval := 1.9

const WINDUP_TIME := 0.4  # så lenge held han lappen i vêret fyrst
const RELEASE_TIME := 0.15
const WINDUP_FRAME := 3
const RELEASE_FRAME := 4

var _release_left := 0.0
# Tilfeldig start, så ikkje alle kastar i takt.
var _throw_left := randf_range(0.8, 1.6)


func _act(delta: float) -> void:
	_walk_towards_target(walk_speed, delta)
	_throw_left -= delta
	_release_left -= delta
	if _throw_left <= 0.0:
		_throw_left = throw_interval
		_release_left = RELEASE_TIME
		flyer_thrown.emit(global_position, global_position.direction_to(target.global_position))

	# Kasterørsla går framfor gåinga.
	if _release_left > 0.0:
		_sprite.frame = RELEASE_FRAME
	elif _throw_left < WINDUP_TIME:
		_sprite.frame = WINDUP_FRAME
