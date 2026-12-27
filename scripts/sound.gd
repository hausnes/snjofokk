extends Node
## All lyd. Dette er ein «autoload»: Godot lagar noden før fyrste scene og
## held han i live når scenene blir bytte. Alle skript kan skrive Sound.play("hit"),
## omtrent som ein modul med felles tilstand i JS eller Python.

const EFFECTS: Array[String] = [
	"throw", "flyer", "hit", "clink", "boss_hit", "hurt", "explosion", "bomb",
	"warning", "menu_move", "menu_select", "win", "game_over", "pickup", "laser",
	"sneeze", "splat", "burp", "flush",
]
const SONGS: Array[String] = ["menu", "level", "boss", "level2", "boss2", "level3", "boss3"]
const MUSIC_VOLUME_DB := -8.0
const MIN_GAP_MS := 40  # ni lappar på likt skal gje éin lyd, ikkje ni
## user:// er ei eiga mappe for spelet, utanfor prosjektet.
const SETTINGS_PATH := "user://settings.cfg"

var _players := {}  # éin avspelar per effekt
var _songs := {}
var _last_played := {}
var _music := AudioStreamPlayer.new()
var _settings := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # lyden går òg i pause

	# Ein «bus» er ein kanal på miksebordet, så musikk og effektar kan styrast kvar for seg.
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), MUSIC_VOLUME_DB)

	for sound in EFFECTS:
		var player := AudioStreamPlayer.new()
		# load() og ikkje preload(): i ein fersk kopi av prosjektet er ikkje
		# lydane importerte enno når Godot les dette skriptet.
		player.stream = load("res://assets/audio/%s.wav" % sound)
		player.bus = "Effects"
		player.max_polyphony = 4  # same lyd kan overlappe seg sjølv
		add_child(player)
		_players[sound] = player

	_music.bus = "Music"
	add_child(_music)
	for song in SONGS:
		var stream: AudioStreamWAV = load("res://assets/audio/music_%s.wav" % song)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		_songs[song] = stream

	_settings.load(SETTINGS_PATH)  # gjer ingenting om fila ikkje finst enno
	for bus in ["Music", "Effects"]:
		_apply(bus, _settings.get_value("sound", bus, true))


func play(sound: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_played.get(sound, -MIN_GAP_MS) < MIN_GAP_MS:
		return
	_last_played[sound] = now
	# Litt ulik tonehøgd kvar gong, så gjentekne lydar ikkje blir masete.
	_players[sound].pitch_scale = randf_range(0.95, 1.05)
	_players[sound].play()


func play_music(song: String) -> void:
	if _music.playing and _music.stream == _songs[song]:
		return
	_music.stream = _songs[song]
	_music.play()


func stop_music() -> void:
	_music.stop()


func is_enabled(bus: String) -> bool:
	return not AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))


## Slå «Music» eller «Effects» av eller på, og hugs valet til neste gong.
func toggle(bus: String) -> void:
	_apply(bus, not is_enabled(bus))
	_settings.set_value("sound", bus, is_enabled(bus))
	_settings.save(SETTINGS_PATH)


func _apply(bus: String, enabled: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not enabled)
