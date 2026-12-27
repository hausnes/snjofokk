class_name Hud
extends CanvasLayer
## Poeng, liv, bosshelse og sluttmelding. Eit CanvasLayer følgjer ikkje kameraet.
##
## process_mode er sett til «Always» i scena, så denne verkar òg i pause.

signal restart_requested
signal menu_requested

const RESTART_DELAY := 0.6  # så eit siste kast ikkje startar spelet på nytt

## Historia endar i kvitt, og brettet tonar fram av det.
static var fade_from_white := false

var _wait_left := 0.0
var _ended := false  # sann når spelaren kan velje nytt forsøk eller meny
var _notice_tween: Tween

@onready var _score: Label = $Score
@onready var _lives: Label = $Lives
@onready var _message: Control = $Message
@onready var _pause: Control = $Pause
@onready var _highscores: HighscorePanel = $Highscores
@onready var _notice: Label = $Notice
@onready var _help: HelpPanel = $HelpPanel
@onready var _boss_bar: Control = $BossBar
@onready var _boss_health: ColorRect = $BossBar/Health
@onready var _boss_width := _boss_health.size.x


func _ready() -> void:
	if fade_from_white:
		fade_from_white = false
		_fade_in()
	$Pause/Buttons/Resume.pressed.connect(_set_paused.bind(false))
	$Pause/Buttons/Help.pressed.connect(_show_help)
	$Pause/Buttons/Menu.pressed.connect(menu_requested.emit)
	_help.closed.connect(_on_help_closed)
	Device.pad_connected.connect(show_notice.bind("HANDKONTROLL TILKOPLA"))
	Device.pad_lost.connect(_on_pad_lost)


func _fade_in() -> void:
	var white := ColorRect.new()
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(white)
	var tween := create_tween()
	tween.tween_property(white, "modulate:a", 0.0, 0.8)
	tween.tween_callback(white.queue_free)


## Historie mellom brett eller etter siste boss. Bruk await for å vente på slutten.
func play_story(pages: Array) -> void:
	Sound.play_music("menu")
	await $Story.play(pages)


func _show_help() -> void:
	_pause.hide()  # skjulte knappar tek ikkje imot tastetrykk
	_help.open()


func _on_help_closed() -> void:
	_pause.show()
	$Pause/Buttons/Help.grab_focus()


## Tomt batteri eller laus kabel skal ikkje koste eit liv.
func _on_pad_lost() -> void:
	if not get_tree().paused:
		_set_paused(true)


func _set_paused(value: bool) -> void:
	Sound.play("menu_select")
	get_tree().paused = value
	_pause.visible = value
	if value:
		$Pause/Buttons/Resume.grab_focus()


func show_score(value: int) -> void:
	_score.text = "POENG %05d" % value  # same formatering som i Python


func show_lives(value: int) -> void:
	_lives.text = "LIV %d" % value


func show_giants(count: int) -> void:
	$Giants.text = str(count)


## Kort melding som tonar ut.
func show_notice(text: String) -> void:
	_notice.text = text
	_notice.modulate.a = 1.0
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.5).set_delay(1.8)


## Stor tekst midt på skjermen, til dømes når bossen byrjar ein ny omgang.
func announce(text: String) -> void:
	var label: Label = $Announcement
	label.text = text
	label.modulate.a = 1.0
	var tween := label.create_tween()
	for i in 3:  # blink
		tween.tween_property(label, "modulate:a", 0.2, 0.0).set_delay(0.2)
		tween.tween_property(label, "modulate:a", 1.0, 0.0).set_delay(0.1)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.6)


## ratio går frå 1 (full helse) til 0.
func show_boss_health(ratio: float) -> void:
	_boss_bar.visible = ratio > 0.0
	_boss_health.size.x = ceilf(_boss_width * ratio)


func set_boss_name(text: String) -> void:
	$BossBar/Name.text = text


func set_notice_color(color: Color) -> void:
	_notice.add_theme_color_override("font_color", color)
	$Announcement.add_theme_color_override("font_color", color)


func show_message(title: String, hint := "KAST RETT FRAM FOR NYTT FORSØK") -> void:
	$Message/Title.text = title
	$Message/Hint.text = hint
	_message.show()
	_ended = true
	_wait_left = RESTART_DELAY


## Slutten på eit spel. Nådde poenga opp på lista, kjem initialane fyrst.
func show_result(title: String, hint: String, score: int, level: int) -> void:
	if Highscores.rank_for(score) == -1:
		show_message(title, hint)
		return
	_highscores.ask(title, score, level)
	var rank: int = await _highscores.entered  # ventar på signalet
	_highscores.show_list(hint + "\nESC ELLER START FOR MENY", rank, false)
	_ended = true
	_wait_left = RESTART_DELAY


func _process(delta: float) -> void:
	if _help.visible or $Story.visible:
		return
	if Input.is_action_just_pressed("back"):
		if _ended:
			menu_requested.emit()
		elif not _highscores.visible:  # der går Esc eitt steg attende
			_set_paused(not _pause.visible)
		return
	if not _ended:
		return
	_wait_left -= delta
	if _wait_left <= 0.0 and Input.is_action_just_pressed("throw_center"):
		restart_requested.emit()
