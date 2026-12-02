extends RefCounted

# 어시장 M5: 상인 둘 + 호스 + 얼음 + 기다리기.
# 생성기(seed=2503 need=hose,ice,wait guards=2 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
const DEF := {
	"id": "m5b-dock-pair",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "두 상인",
	"tip": "둘이 엇갈릴 때를 기다려요.",
	"map": [
		"#######",
		"#....##",
		"#E##.##",
		"#.#...#",
		"#.##.S#",
		"#..I..#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 3]], "facing": 3, "look": "merchant"},
		{"type": "aide", "path": [[1, 4]], "facing": 2, "look": "merchant"},
	],
	"hoses": [
		{"x": 0, "y": 1, "dir": 1, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "wait"],
	"par": 14,
	"solution": "↓←←··→↑↑↑↑←←←↓",
}
