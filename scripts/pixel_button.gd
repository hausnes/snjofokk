class_name PixelButton
extends Button
## Menyknapp som lagar lyd, og som òg kan veljast med kasteknappen (X),
## sidan fingrane alt ligg der.


func _ready() -> void:
	focus_entered.connect(Sound.play.bind("menu_move"))
	mouse_entered.connect(grab_focus)


func _unhandled_input(event: InputEvent) -> void:
	if has_focus() and is_visible_in_tree() and event.is_action_pressed("throw_center"):
		get_viewport().set_input_as_handled()
		pressed.emit()
