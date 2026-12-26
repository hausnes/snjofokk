extends Control
## Startmenyen. Knappane er vanlege Button-nodar, så Godot tek seg av
## piltastar, Enter, mus og handkontroll.

const GAME_SCENE := "res://scenes/main.tscn"

## static høyrer til skriptet, ikkje noden, så --boss berre gjeld fyrste gong.
static var _checked_arguments := false

var _panel_wait := 0.0

@onready var _panel: HighscorePanel = $HighscorePanel
@onready var _cursor: Sprite2D = $Cursor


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
	$Buttons/Highscores.pressed.connect(_show_highscores)
	$Buttons/Help.pressed.connect(_show_help)
	$HelpPanel.closed.connect(_on_help_closed)
	$Buttons/Music.pressed.connect(_toggle.bind("Music"))
	$Buttons/Effects.pressed.connect(_toggle.bind("Effects"))
	$Buttons/Vibration.pressed.connect(_toggle_vibration)
	$Buttons/Quit.pressed.connect(get_tree().quit)
	$Buttons/Quit.visible = not OS.has_feature("web")  # ei nettside kan ikkje avslutte seg sjølv
	_update_labels()

	$Buttons/Start.grab_focus()
	$Nisse.walk(true)
	Sound.play_music("menu")


func _process(delta: float) -> void:
	_show_pad_options(Device.has_pad())
	if $HelpPanel.visible:
		return
	if _panel.visible:
		_close_highscores_on_input(delta)
		return
	# Snøballen peikar på den valde knappen.
	var focused := get_viewport().gui_get_focus_owner()
	if focused:
		_cursor.position = focused.global_position + Vector2(-10, focused.size.y / 2.0)


func _start(level_number: int, practice_boss: bool) -> void:
	Sound.play("menu_select")
	Main.level_number = level_number
	Main.carried = {}
	Main.practice_boss = practice_boss
	get_tree().change_scene_to_file(GAME_SCENE)


func _show_pad_options(pad: bool) -> void:
	$PadLabel.visible = pad
	# Fell kontrollen ut medan valet er markert, må ein annan knapp ta over.
	if not pad and $Buttons/Vibration.has_focus():
		$Buttons/Effects.grab_focus()
	$Buttons/Vibration.visible = pad


func _toggle_vibration() -> void:
	Device.toggle_vibration()
	Sound.play("menu_select")
	_update_labels()


func _show_help() -> void:
	$Buttons.hide()
	$HelpPanel.open()


func _on_help_closed() -> void:
	$Buttons.show()
	$Buttons/Help.grab_focus()


func _show_highscores() -> void:
	Sound.play("menu_select")
	_panel.show_list("KAST ELLER ESC: ATTENDE")
	_panel_wait = 0.2  # trykket som opna lista, skal ikkje lukke henne
	$Buttons.hide()  # skjulte knappar tek ikkje imot tastetrykk


func _close_highscores_on_input(delta: float) -> void:
	_panel_wait -= delta
	if _panel_wait > 0.0:
		return
	for action in ["throw_center", "ui_accept", "ui_cancel", "back"]:
		if Input.is_action_just_pressed(action):
			_panel.hide()
			$Buttons.show()
			$Buttons/Highscores.grab_focus()
			return


func _toggle(bus: String) -> void:
	Sound.toggle(bus)
	Sound.play("menu_select")
	_update_labels()


func _update_labels() -> void:
	$Buttons/Vibration.text = "VIBRASJON: " + ("PÅ" if Device.vibration else "AV")
	$Buttons/Music.text = "MUSIKK: " + _on_off("Music")
	$Buttons/Effects.text = "LYDEFFEKTAR: " + _on_off("Effects")


func _on_off(bus: String) -> String:
	return "PÅ" if Sound.is_enabled(bus) else "AV"
