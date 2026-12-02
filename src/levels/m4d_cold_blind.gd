extends RefCounted

# 어시장 M4: 호스 + 얼음 + 먹물 눈가림.
# 생성기(seed=1405 need=hose,ink_blind,tube ink=1 cams=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m4d-cold-blind",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "얼음 너머",
	"tip": "먹물로 가리고 얼음에서 쉬어요.",
	"map": [
		"#######",
		"#I....#",
		"#S##..#",
		"#.###.#",
		"#.###.#",
		"#...E.#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 1, "y": 4, "facing": 2, "look": "stall"},
	],
	"hoses": [
		{"x": 4, "y": 0, "dir": 2, "period": 3, "phase": 0},
	],
	"tubes": 1,
	"requires": ["hose", "tube", "ink_blind"],
	"par": 12,
	"solution": "T↓↑·→→→↓→↓↓↓←",
}
