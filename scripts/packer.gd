class_name Packer
extends Boss
## Overpakkaren: ei pakkemaskin som fyller toppen av skjermen. Boss på brett 2.
##
## Sjølve maskina toler alt. Berre luka kan skadast, og ho flyttar seg mellom
## tre stader. hatch.gd sender treffa hit.

const LASER_SCENE := preload("res://scenes/laser.tscn")
const CALM_ATTACKS: Array[StringName] = [&"_attack_gifts", &"_attack_lasers", &"_attack_rolls"]
const ANGRY_ATTACKS: Array[StringName] = [
	&"_attack_lasers", &"_attack_gifts", &"_attack_rolls", &"_attack_gifts", &"_attack_lasers",
]
const HATCH_SPOTS: Array[float] = [-64.0, 0.0, 64.0]
const COLUMNS := 7
const COLUMN_WIDTH := 32.0
const MAX_ROLLS := 3
const ANGRY_BELT_SPEED := 62.0

var _spot := 1
var _warned: Array[int] = []  # stripene der det snart dett gåver

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _hatch: Node2D = $Hatch


func _physics_process(delta: float) -> void:
	super(delta)
	_sprite.offset.x = randi_range(-1, 1) if _shaking else 0


## Treff på maskina utanfor luka.
func take_hit(_damage := 1) -> void:
	if not _defeated:
		Sound.play("clink")


## Kalla av hatch.gd.
func hit_hatch(damage: int) -> void:
	super.take_hit(damage)


func _attacks(angry: bool) -> Array[StringName]:
	return ANGRY_ATTACKS if angry else CALM_ATTACKS


## Flytt luka til ein av dei to andre stadene.
func _reposition(angry: bool) -> void:
	_spot = (_spot + randi_range(1, 2)) % HATCH_SPOTS.size()
	if angry:
		get_tree().call_group("belts", "reverse")
	var tween := _new_tween()
	tween.tween_property(_hatch, "position:x", HATCH_SPOTS[_spot], 0.45 if angry else 0.7)
	await tween.finished


func _show_open(value: bool) -> void:
	$Hatch/Sprite2D.frame = 1 if value else 0


func _update_look() -> void:
	_sprite.frame = 1 if _is_hurting() else 2 if _is_angry() else 0


func _on_angry() -> void:
	_sprite.self_modulate = Color(1.0, 0.75, 0.7)
	get_tree().set_group("belts", "speed", ANGRY_BELT_SPEED)


func _die() -> void:
	_warn([])
	$Hatch/CollisionShape2D.set_deferred("disabled", true)
	super()


# --- Angrepa ---

## Gåver dett i nokre av dei sju stripene. Dei andre er trygge.
func _attack_gifts() -> void:
	for wave in (4 if _is_angry() else 3):
		var columns: Array[int] = []
		columns.assign(range(COLUMNS))
		columns.shuffle()
		_warn(columns.slice(0, 5 if _is_angry() else 4))
		Sound.play("warning")
		await _wait(0.65 if _is_angry() else 0.8)
		for column in _warned:
			gift_dropped.emit(Vector2(_column_x(column), global_position.y + 30.0))
		_warn([])
		await _wait(0.35)


## Vifte av strålar frå luka, sikta mot nissen.
func _attack_lasers() -> void:
	var side_beams := 2 if _is_angry() else 1
	for volley in (3 if _is_angry() else 2):
		var from := _hatch.global_position + Vector2(0, 8)
		var aim := from.direction_to(target.global_position)
		for i in range(-side_beams, side_beams + 1):
			var laser: Laser = LASER_SCENE.instantiate()
			laser.position = to_local(from)
			laser.direction = aim.rotated(deg_to_rad(24.0 * i))
			laser.warning_time = 0.6 if _is_angry() else 0.75
			add_child(laser)
		await _wait(1.0 if _is_angry() else 1.2)


## Slepp teiprullar ut av luka, men aldri fleire enn MAX_ROLLS på ein gong.
func _attack_rolls() -> void:
	for i in (3 if _is_angry() else 2):
		if get_tree().get_node_count_in_group("tape_rolls") < MAX_ROLLS:
			minion_released.emit("O", _hatch.global_position + Vector2(0, 16))
		await _wait(0.7)
	await _wait(0.8)


# --- Varselstriper ---

func _warn(columns: Array[int]) -> void:
	_warned = columns
	queue_redraw()


func _column_x(column: int) -> float:
	return arena.position.x + (column + 0.5) * COLUMN_WIDTH


## Godot kallar denne når noden skal teiknast. Koordinatane er lokale.
func _draw() -> void:
	for column in _warned:
		var top := to_local(Vector2(_column_x(column) - 12.0, global_position.y + 28.0))
		var height := arena.end.y - global_position.y - 28.0
		draw_rect(Rect2(top, Vector2(24, height)), Color(0.9, 0.25, 0.25, 0.3))
