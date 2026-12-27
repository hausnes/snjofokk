class_name Projectile
extends Area2D
## Noko som flyg rett fram: snøballen til nissen og lappen til seljaren.
##
## Dei to scenene deler dette skriptet. Skilnaden ligg i innstillingane:
## fart, bilete og kollisjonsmaske (kva dei kan treffe).

## Kastet trefte noko. main.gd lagar sprut i same farge.
signal splashed(at: Vector2, direction: Vector2, color: Color)

@export var speed := 220.0
@export var sound := "flyer"  # spelt når det blir kasta
@export var splash_color := Color(0.62, 0.77, 0.9)

var direction := Vector2.UP


func _ready() -> void:
	# Kople signal til funksjonar, som addEventListener i JS.
	body_entered.connect(_on_body_entered)
	$VisibleOnScreenNotifier2D.screen_exited.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	# «Duck typing», som i Python: alt som har take_hit() kan skadast.
	if body.has_method("take_hit"):
		body.take_hit()
	splashed.emit(global_position, direction, splash_color)
	# Alt som blir treft stoppar kastet. queue_free slettar noden når det er
	# trygt, på slutten av biletet.
	queue_free()
