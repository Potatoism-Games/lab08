extends RefCounted

# 어시장 M5: 좌판 주인 셋이 모여 있고 상인이 지킨다. 호스 + 얼음.
# 생성기(seed=4604 need=hose,ice,enemy cams=3 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m5g-dock-ring",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "좌판 셋",
	"tip": "셋이 다른 데를 볼 때 지나가요.",
	"map": [
		"#######",
		"#S....#",
		"##...I#",
		"##....#",
		"#.....#",
		"#...E.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 3]], "facing": 2, "look": "merchant"},
		{"type": "guard", "x": 4, "y": 4, "facing": 3, "look": "stall"},
		{"type": "guard", "x": 5, "y": 4, "facing": 1, "look": "stall"},
		{"type": "guard", "x": 3, "y": 4, "facing": 2, "look": "stall"},
	],
	"hoses": [
		{"x": 6, "y": 5, "dir": 3, "period": 4, "phase": 3},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 14,
	"solution": "→↓→→→·←↓←←↓↓→→",
}
