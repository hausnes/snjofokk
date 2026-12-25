class_name Laser
extends Area2D
## Laserstråle: fyrst ei stipla siktelinje, så ein farleg stråle.
## Hindringar stoppar han.

const MAX_LENGTH := 340.0
const WIDTH := 5.0
const FIRE_TIME := 0.25

var direction := Vector2.DOWN
var warning_time := 0.75

var _time := 0.0
var _firing := false
var _length := 0.0
var _shape := RectangleShape2D.new()


func _ready() -> void:
	rotation = direction.angle()  # no peikar x-aksen til noden langs strålen
	$CollisionShape2D.shape = _shape
	$CollisionShape2D.disabled = true  # ufarleg medan han siktar
	_measure()


func _physics_process(delta: float) -> void:
	_time += delta
	if not _firing and _time >= warning_time:
		_firing = true
		# Å slå på forma verkar òg når både strålen og nissen står stille.
		# Å byte collision_layer her gav ikkje treff.
		$CollisionShape2D.disabled = false
		Sound.play("laser")
	if _time >= warning_time + FIRE_TIME:
		queue_free()
	_measure()
	queue_redraw()


## Finn ut kor langt strålen når før noko er i vegen.
func _measure() -> void:
	var to := global_position + direction * MAX_LENGTH
	var query := PhysicsRayQueryParameters2D.create(global_position, to, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var length := MAX_LENGTH if hit.is_empty() else global_position.distance_to(hit.position)
	if is_equal_approx(length, _length):
		return
	_length = length
	_shape.size = Vector2(maxf(_length, 1.0), WIDTH)
	$CollisionShape2D.position.x = _length / 2.0


func _draw() -> void:
	var end := Vector2(_length, 0)
	if _firing:
		draw_line(Vector2.ZERO, end, Color(0.77, 0.21, 0.24), WIDTH + 1.0)
		draw_line(Vector2.ZERO, end, Color.WHITE, 2.0)
	elif int(_time * 14.0) % 3 != 0:
		draw_dashed_line(Vector2.ZERO, end, Color(1.0, 0.35, 0.35), 1.0, 5.0)
