extends RefCounted

# 어시장 M2: 얼음 혼자 써 보기. 좌판 주인 하나.
# 생성기(seed=1201 need=ice cams=1 ice=1 pools=0-1 w=7 h=7 noback=1 maxwait=1).
const DEF := {
	"id": "m2e-ice-solo",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "얼음 한 칸",
	"tip": "얼음에서 물을 채우고 가요.",
	"map": [
		"#######",
		"#.....#",
		"#S..#.#",
		"#..##.#",
		"#.....#",
		"#.I..E#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 4, "facing": 1, "look": "stall"},
	],
	"requires": ["ice"],
	"par": 8,
	"solution": "→↓↓↓·→→→",
}
