extends Control
## Startmenyen. Knappane er vanlege Button-nodar, så Godot tek seg av
## piltastar, Enter, mus og handkontroll.

const GAME_SCENE := "res://scenes/main.tscn"

## static høyrer til skriptet, ikkje noden, så --boss berre gjeld fyrste gong.
static var _checked_arguments := false

@onready var _cursor: Sprite2D = $Cursor
@onready var _nisse: Sprite2D = $Nisse


func _ready() -> void:
	if not _checked_arguments:
		_checked_arguments = true
		if "--boss" in OS.get_cmdline_user_args():
			# Scena er midt i å bli lasta, så bytet må vente til etterpå.
			_start.call_deferred(1, true)
			return

	$Buttons/Start.pressed.connect(_start.bind(1, false))
	$Buttons/Level2.pressed.connect(_start.bind(2, false))
	$Buttons/Practice.pressed.connect(_start.bind(1, true))
	$Buttons/Practice2.pressed.connect(_start.bind(2, true))
	$Buttons/Music.pressed.connect(_toggle.bind("Music"))
	$Buttons/Effects.pressed.connect(_toggle.bind("Effects"))
	$Buttons/Quit.pressed.connect(get_tree().quit)
	$Buttons/Quit.visible = not OS.has_feature("web")  # ei nettside kan ikkje avslutte seg sjølv
	_update_labels()

	$Buttons/Start.grab_focus()
	Sound.play_music("menu")


func _process(_delta: float) -> void:
	# Snøballen peikar på den valde knappen.
	var focused := get_viewport().gui_get_focus_owner()
	if focused:
		_cursor.position = focused.global_position + Vector2(-10, focused.size.y / 2.0)
	_nisse.frame = 1 + int(Time.get_ticks_msec() / 160.0) % 2


func _start(level_number: int, practice_boss: bool) -> void:
	Sound.play("menu_select")
	Main.level_number = level_number
	Main.carried = {}
	Main.practice_boss = practice_boss
	get_tree().change_scene_to_file(GAME_SCENE)


func _toggle(bus: String) -> void:
	Sound.toggle(bus)
	Sound.play("menu_select")
	_update_labels()


func _update_labels() -> void:
	$Buttons/Music.text = "MUSIKK: " + _on_off("Music")
	$Buttons/Effects.text = "LYDEFFEKTAR: " + _on_off("Effects")


func _on_off(bus: String) -> String:
	return "PÅ" if Sound.is_enabled(bus) else "AV"
