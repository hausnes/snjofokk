extends Control
## Startmenyen. Knappane er vanlege Button-nodar, så Godot tek seg av
## piltastar, Enter, mus og handkontroll.

const GAME_SCENE := "res://scenes/main.tscn"

## static høyrer til skriptet, ikkje noden, så --boss berre gjeld fyrste gong.
static var _checked_arguments := false

var _panel_wait := 0.0
var _submenu: Control  # undermenyen som er open, eller null
var _opened_from: Control  # knappen som opna han

@onready var _panel: HighscorePanel = $HighscorePanel
@onready var _cursor: Sprite2D = $Cursor


func _ready() -> void:
	if not _checked_arguments:
		_checked_arguments = true
		if "--boss" in OS.get_cmdline_user_args():
			# Scena er midt i å bli lasta, så bytet må vente til etterpå.
			_start.call_deferred(1, true)
			return

	$Buttons/Start.pressed.connect(_new_game)
	$Buttons/Practice.pressed.connect(_open_submenu.bind($PracticeButtons))
	$Buttons/Story.pressed.connect(_show_story)
	$Buttons/Settings.pressed.connect(_open_submenu.bind($SettingsButtons))
	$PracticeButtons/Level2.pressed.connect(_start.bind(2, false))
	$PracticeButtons/Level3.pressed.connect(_start.bind(3, false))
	$PracticeButtons/Boss1.pressed.connect(_start.bind(1, true))
	$PracticeButtons/Boss2.pressed.connect(_start.bind(2, true))
	$PracticeButtons/Boss3.pressed.connect(_start.bind(3, true))
	for submenu in [$PracticeButtons, $SettingsButtons]:
		submenu.get_node("Back").pressed.connect(_close_submenu)
	$Buttons/Highscores.pressed.connect(_show_highscores)
	$Buttons/Help.pressed.connect(_show_help)
	$HelpPanel.closed.connect(_on_help_closed)
	$SettingsButtons/Music.pressed.connect(_toggle.bind("Music"))
	$SettingsButtons/Effects.pressed.connect(_toggle.bind("Effects"))
	$SettingsButtons/Vibration.pressed.connect(_toggle_vibration)
	$Buttons/Quit.pressed.connect(get_tree().quit)
	$Buttons/Quit.visible = not OS.has_feature("web")  # ei nettside kan ikkje avslutte seg sjølv
	$SettingsButtons/Language.pressed.connect(_switch_language)
	$LanguageButton.pressed.connect(_switch_language)
	Device.changed.connect(_update_labels)  # L på tastaturet, LB på kontrollen
	_update_labels()

	$Buttons/Start.grab_focus()
	$Nisse.walk(true)
	Sound.play_music("menu")


func _process(delta: float) -> void:
	_show_pad_options(Device.has_pad())
	$LanguageButton.visible = not ($HelpPanel.visible or $Story.visible or _panel.visible)
	if $HelpPanel.visible or $Story.visible:
		return
	if _panel.visible:
		_close_highscores_on_input(delta)
		return
	if Input.is_action_just_pressed("language"):
		_switch_language()
	if _submenu and (Input.is_action_just_pressed("back") or Input.is_action_just_pressed("ui_cancel")):
		_close_submenu()
	# Snøballen peikar på den valde knappen.
	var focused := get_viewport().gui_get_focus_owner()
	if focused:
		_cursor.position = focused.global_position + Vector2(-10, focused.size.y / 2.0)


## Undermenyane er eigne knapperekkjer på same stad. Berre éi er synleg om gongen.
func _open_submenu(submenu: Control) -> void:
	Sound.play("menu_select")
	_opened_from = get_viewport().gui_get_focus_owner()
	_submenu = submenu
	$Buttons.hide()
	submenu.show()
	submenu.get_child(0).grab_focus()


func _close_submenu() -> void:
	Sound.play("menu_select")
	_submenu.hide()
	_submenu = null
	$Buttons.show()
	_opened_from.grab_focus()


## Fyrste gong får spelaren historia. Sidan går det rett på brettet.
func _new_game() -> void:
	if not Story.is_seen():
		Sound.play("menu_select")
		$Buttons.hide()
		await $Story.play(Story.INTRO)
		Hud.fade_from_white = $Story.ended_white
	_start(1, false)


func _show_story() -> void:
	Sound.play("menu_select")
	$Buttons.hide()
	await $Story.play(Story.INTRO)
	$Buttons.show()
	$Buttons/Story.grab_focus()


func _start(level_number: int, practice_boss: bool) -> void:
	Sound.play("menu_select")
	Main.level_number = level_number
	Main.carried = {}
	Main.practice_boss = practice_boss
	get_tree().change_scene_to_file(GAME_SCENE)


func _show_pad_options(pad: bool) -> void:
	$PadLabel.visible = pad
	# Fell kontrollen ut medan valet er markert, må ein annan knapp ta over.
	if not pad and $SettingsButtons/Vibration.has_focus():
		$SettingsButtons/Effects.grab_focus()
	$SettingsButtons/Vibration.visible = pad


## Faste tekstar i scena byter av seg sjølve. Dei som er sette i kode, må oppdaterast.
func _switch_language() -> void:
	Language.toggle()
	Sound.play("menu_select")
	_update_labels()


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
	_panel.show_list(tr("MENU_CLOSE_HINT"))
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
	$SettingsButtons/Vibration.text = tr("SETTINGS_VIBRATION") % _on_off(Device.vibration)
	$SettingsButtons/Music.text = tr("SETTINGS_MUSIC") % _on_off(Sound.is_enabled("Music"))
	$SettingsButtons/Effects.text = tr("SETTINGS_EFFECTS") % _on_off(Sound.is_enabled("Effects"))
	# Knappen i hjørnet står på det andre språket, så alle skjønar han.
	$LanguageButton.text = tr("LANGUAGE_SWITCH") % Device.label("language")


func _on_off(enabled: bool) -> String:
	return tr("SETTINGS_ON" if enabled else "SETTINGS_OFF")
