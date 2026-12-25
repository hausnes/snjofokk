class_name Scanner
extends Enemy
## Skannaren: står stille, siktar på nissen og skyt laser.

const LASER_SCENE := preload("res://scenes/laser.tscn")
const LENS := Vector2(0, -5)

@export var interval := 2.3

var _shot_left := 0.7
var _laser: Laser


func _act(delta: float) -> void:
	if not target.screen_rect.has_point(global_position):
		return
	_shot_left -= delta
	if _shot_left <= 0.0:
		_shot_left = interval
		_laser = LASER_SCENE.instantiate()
		_laser.position = LENS
		_laser.direction = (global_position + LENS).direction_to(target.global_position)
		add_child(_laser)


func take_hit(damage := 1) -> void:
	super(damage)  # som super.take_hit(damage) i JS
	# Ein slått skannar skal ikkje skyte.
	if _defeated and is_instance_valid(_laser):
		_laser.queue_free()
