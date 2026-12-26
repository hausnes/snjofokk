class_name Footprints
extends Node2D
## Fotspor etter alle i gruppa «walkers». Dei bleiknar og forsvinn.

const STRIDE := 8.0  # pikslar mellom kvart spor
const TELEPORT := 30.0  # lengre hopp er ikkje gåing, til dømes nytt liv
const FEET := Vector2(0, 9)  # frå midten av figuren til føtene
const PRINT_SIZE := Vector2(3, 4)

var color := Color.WHITE  # desse to blir sette av main.gd
var lifetime := 5.0

var _prints: Array[Dictionary] = []  # eldste fyrst
var _last_step := {}  # node -> {"at": Vector2, "side": 1.0 eller -1.0}


func _physics_process(delta: float) -> void:
	for step in _prints:
		step.age += delta
	while not _prints.is_empty() and _prints[0].age >= lifetime:
		_prints.pop_front()

	# Byggjer tabellen på nytt, så sletta fiendar fell ut av seg sjølve.
	var current := {}
	for walker: Node2D in get_tree().get_nodes_in_group("walkers"):
		current[walker] = _follow(walker, _last_step.get(walker))
	_last_step = current
	queue_redraw()


## Set eit spor om figuren har gått langt nok sidan sist.
func _follow(walker: Node2D, last: Variant) -> Dictionary:
	var at := walker.global_position
	if last == null:
		return {"at": at, "side": 1.0}
	var moved: Vector2 = at - last.at
	if moved.length() < STRIDE:
		return last
	if moved.length() < TELEPORT:
		# orthogonal() er 90 grader på gangretninga: annakvart spor på kvar side.
		var offset: Vector2 = moved.normalized().orthogonal() * 3.0 * last.side
		_prints.append({"at": at + FEET + offset, "age": 0.0})
	return {"at": at, "side": -last.side}


func _draw() -> void:
	for step in _prints:
		var faded := color
		# Full styrke den fyrste halvdelen, så bleiknar sporet.
		faded.a *= clampf(2.0 * (1.0 - step.age / lifetime), 0.0, 1.0)
		draw_rect(Rect2((step.at - PRINT_SIZE / 2.0).round(), PRINT_SIZE), faded)
