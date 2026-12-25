class_name Robot
extends Enemy
## Robotnissen: går mot deg, siktar og spring til.
##
## Skriven som ei tilstandsmaskin: han er alltid i nøyaktig éin tilstand.

enum State { WALK, AIM, DASH, REST }

@export var walk_speed := 34.0
@export var dash_speed := 165.0

const DASH_RANGE := 125.0
const DURATIONS := {State.AIM: 0.5, State.DASH: 0.6, State.REST: 0.7}

var _state := State.WALK
var _time_left := 0.0
var _dash_direction := Vector2.DOWN


func _act(delta: float) -> void:
	_time_left -= delta
	_sprite.offset.x = 0
	match _state:
		State.WALK:
			_walk_towards_target(walk_speed, delta)
			var on_screen := target.screen_rect.has_point(global_position)
			if on_screen and global_position.distance_to(target.global_position) < DASH_RANGE:
				Sound.play("warning")
				_enter(State.AIM)
		State.AIM:
			_sprite.frame = 0
			_sprite.offset.x = randi_range(-1, 1)  # ristar som åtvaring
			if _time_left <= 0.0:
				_dash_direction = global_position.direction_to(target.global_position)
				_enter(State.DASH)
		State.DASH:
			velocity = _dash_direction * dash_speed
			move_and_slide()
			_walk_time += delta
			_sprite.frame = 1 + int(_walk_time * 16.0) % 2
			if _time_left <= 0.0 or get_slide_collision_count() > 0:
				_enter(State.REST)
		State.REST:
			_sprite.frame = 0
			if _time_left <= 0.0:
				_enter(State.WALK)


func _enter(state: State) -> void:
	_state = state
	_time_left = DURATIONS.get(state, 0.0)
