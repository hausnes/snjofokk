class_name Level1
## Brett 1 som rein data. Spelet les radene ovanfrå og ned.
##
## Kvar rad er [avstand, teikn]. Avstanden er i ruter à 16 pikslar frå start.
## Dei 14 teikna er rutene frå venstre til høgre:
##   T = gran, V = vedstabel (to ruter brei), . = snø
##   S = reklameseljar, D = pakkedrone, R = robotnisse
##   U = ullsokkar, M = vottar, P = spark, K = kakao, B = kjempesnøball

## Her stoppar skjermen og bossen kjem. Dei 16 siste rutene er arenaen.
const LENGTH := 118

const NAME := "LEVEL_1_NAME"
const GROUND := preload("res://assets/snow.png")
const NOTICE_COLOR := Color(0.149, 0.133, 0.227)
const FOOTPRINT_COLOR := Color(0.66, 0.76, 0.88)  # djupe spor i snøen
const FOOTPRINT_TIME := 5.0
const MUSIC := "level"
const BOSS_MUSIC := "boss"
const BOSS := preload("res://scenes/director.tscn")
const OBSTACLES := {
	"T": preload("res://scenes/tree.tscn"),
	"V": preload("res://scenes/logs.tscn"),
}

const ROWS := [
	[1, "T............T"],
	[4, "T...........T."],
	[7, ".T.....S.....T"],
	[9, "..........B..."],
	[10, "T....V.......T"],
	[13, "...S.....T...."],
	[15, "..U..........."],
	[16, "T.........V..T"],
	[18, "....S....S...."],
	[21, "TT....T.....TT"],
	[24, "...D...S......"],
	[27, "T.V.......V..T"],
	[29, "......M......."],
	[30, "...S......S..."],
	[33, "TTT.......TTT."],
	[36, "......R......."],
	[38, "T....V.V.....T"],
	[41, "..S....B....S."],
	[44, ".T....T....T.."],
	[47, "....S...S..D.."],
	[50, "T.......V....T"],
	[52, "......P......."],
	[53, "TTTT......TTTT"],
	[55, "......S......."],
	[58, "..V.......V..."],
	[60, "..R...S...R..."],
	[64, "T.....TT.....T"],
	[66, "..B.........U."],
	[67, "...S.D....S..."],
	[70, "TT.V......V.TT"],
	[73, "...R..SS......"],
	[77, ".T...T..T...T."],
	[79, "......K......."],
	[80, "..S...D...S..."],
	[83, "TTTTT....TTTTT"],
	[86, "..D...RR......"],
	[90, "T..V.....V...T"],
	[91, ".M..........B."],
	[92, ".S....R....S.."],
	[96, "T.....V......T"],
	[99, "...S.R..R.S..."],
	[108, "..V.......V..."],
]
