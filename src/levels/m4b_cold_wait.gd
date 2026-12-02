extends RefCounted

# 어시장 M4: 호스 + 얼음 + 기다리기.
# 생성기(seed=1406 need=hose,ice,wait guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
const DEF := {
	"id": "m4b-cold-wait",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "냉동 선반",
	"tip": "물줄기가 올 때까지 한 턴 기다려요.",
	"map": [
		"#######",
		"###..I#",
		"###.#.#",
		"##..#E#",
		"##..#.#",
		"#S....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 4]], "facing": 2, "look": "merchant"},
	],
	"hoses": [
		{"x": 2, "y": 2, "dir": 2, "period": 3, "phase": 1},
	],
	"requires": ["hose", "ice", "wait"],
	"par": 11,
	"solution": "→↑↑→↑↑→→·↓↓",
}
