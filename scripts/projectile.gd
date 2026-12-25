class_name Projectile
extends Area2D
## Noko som flyg rett fram: snøballen til nissen og lappen til seljaren.
##
## Dei to scenene deler dette skriptet. Skilnaden ligg i innstillingane:
## fart, bilete og kollisjonsmaske (kva dei kan treffe).

@export var speed := 220.0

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
	# Alt som blir treft stoppar kastet. queue_free slettar noden når det er
	# trygt, på slutten av biletet.
	queue_free()
