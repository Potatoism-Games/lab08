extends RefCounted

# 어시장 M4: 호스 + 얼음 + 좌판 주인 둘.
# 생성기(seed=1404 need=hose,ice,enemy cams=2 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m4f-cold-stalls",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "두 좌판",
	"tip": "두 사람이 같은 곳을 안 볼 때 가요.",
	"map": [
		"#######",
		"#.....#",
		"#.##..#",
		"#.##.S#",
		"#.#.I.#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 5, "facing": 0, "look": "stall"},
		{"type": "guard", "x": 3, "y": 4, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 1, "y": 6, "dir": 0, "period": 2, "phase": 0},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 13,
	"solution": "←↓·↑↑↑←←←↓↓↓↓",
}
