class_name Level3
## Brett 3: Feberdraumen. Same format som level_1.gd, men med sjuke versjonar av
## fiendane. ENEMIES byter dei ut, så teikna tyder det same som før.
##   T = pilleglas, V = lommetørkle (to ruter breie), W = sleip dam
##   S = basill, D = spydrone, R = virus, O = dorull, L = febertermometer
##   v = lite virus, kjem når eit stort blir slått
##   U = ullsokkar, M = vottar, P = spark, K = kakao, B = kjempesnøball

## Her stoppar skjermen og bossen kjem. Dei 16 siste rutene er arenaen.
const LENGTH := 136

const NAME := "FEBERDRAUMEN"
const PROLOGUE := Story.FEVER
const GROUND := preload("res://assets/fever_floor.png")
const GROUND_MATERIAL := preload("res://assets/fever.tres")
const NOTICE_COLOR := Color(0.149, 0.133, 0.227)
const FOOTPRINT_COLOR := Color(0.66, 0.42, 0.55, 0.7)
const FOOTPRINT_TIME := 3.0
const MUSIC := "level3"
const BOSS_MUSIC := "boss3"
const BOSS := preload("res://scenes/sickness.tscn")

const ENEMIES := {
	"S": preload("res://scenes/germ.tscn"),
	"D": preload("res://scenes/spew_drone.tscn"),
	"R": preload("res://scenes/virus.tscn"),
	"v": preload("res://scenes/virus_small.tscn"),
	"O": preload("res://scenes/paper_roll.tscn"),
	"L": preload("res://scenes/thermometer.tscn"),
}
const OBSTACLES := {
	"T": preload("res://scenes/pills.tscn"),
	"V": preload("res://scenes/tissues.tscn"),
	"W": preload("res://scenes/puddle.tscn"),
}

# Kast og eksplosjonar er òg grøne her.
const FLYER := preload("res://scenes/snot.tscn")
const BOSS_FLYER := preload("res://scenes/goo.tscn")
const SHARD := preload("res://scenes/goo.tscn")
const BOMB := preload("res://scenes/goo_ball.tscn")
const PUDDLES := true
const BOSS_SHARDS := 5
const SPLASH_COLOR := Color(0.49, 0.75, 0.26)
const BLAST_TINT := Color(0.7, 1.0, 0.45)

const ROWS := [
	[2, "T............T"],
	[5, "T......V.....T"],
	[9, "....S....S...."],
	[13, "..W.......W..."],
	[15, "......B......."],
	[18, "T...T....T...T"],
	[21, ".....S....S..."],
	[25, "......R......."],
	[29, "..V.......V..."],
	[31, "..U..........."],
	[34, "...S...L...S.."],
	[38, "T....W..W....T"],
	[41, "...O.........."],
	[45, "..D......B...."],
	[49, "T..V.....V...T"],
	[52, "....R....S...."],
	[55, "...........M.."],
	[58, "TTT...W....TTT"],
	[61, "......L......."],
	[64, "..S........S.."],
	[68, "T...T.....T..T"],
	[71, "......R......."],
	[74, "..O........O.."],
	[78, "......P......."],
	[81, "..W...V....W.."],
	[84, "D............."],
	[87, "....S....S...."],
	[91, "TT....L.....TT"],
	[95, "...R......R..."],
	[98, "......K......."],
	[101, "T..W..T..W...T"],
	[104, "...S...S...S.."],
	[108, "..D........B.."],
	[111, "V....O.....V.."],
	[115, "L....T.T.....L"],
	[118, "U.....R......."],
	[122, "...S.....S...."],
	[125, "M...........B."],
]
