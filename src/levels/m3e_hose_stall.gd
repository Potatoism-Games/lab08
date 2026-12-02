extends RefCounted

# 어시장 M3: 호스 + 좌판 주인.
# 생성기(seed=1302 need=hose,enemy cams=1 hoses=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m3e-hose-stall",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "경매 대기줄",
	"tip": "물줄기 칸에서 시야를 피해요.",
	"talk": ["사람들이 줄 서 있어…"],
	"map": [
		"#######",
		"#.....#",
		"#.#.#.#",
		"#S#.#.#",
		"#~#.#.#",
		"#....E#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 4, "y": 5, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 2, "phase": 1},
	],
	"requires": ["hose", "enemy"],
	"par": 10,
	"solution": "↑↑→→→→↓↓↓↓",
}
