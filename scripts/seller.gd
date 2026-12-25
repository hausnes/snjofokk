class_name Seller
extends Enemy
## Reklameseljaren: går mot nissen og kastar tilbodslappar.

@export var walk_speed := 26.0
@export var throw_interval := 1.9

# Tilfeldig start, så ikkje alle kastar i takt.
var _throw_left := randf_range(0.8, 1.6)


func _act(delta: float) -> void:
	_walk_towards_target(walk_speed, delta)
	_throw_left -= delta
	if _throw_left <= 0.0:
		_throw_left = throw_interval
		flyer_thrown.emit(global_position, global_position.direction_to(target.global_position))
