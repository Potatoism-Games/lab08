extends RefCounted

# 어시장 M5: 상인 + 좌판 주인 둘 + 호스 + 얼음.
# 생성기(seed=1505 need=hose,ice,enemy cams=2 guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m5c-dock-watch",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "감시하는 눈",
	"tip": "물줄기와 시야를 함께 세어요.",
	"talk": ["눈이 세 쌍이야…"],
	"map": [
		"#######",
		"#..S.I#",
		"#.....#",
		"#.....#",
		"#.....#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 3], [3, 3], [2, 3], [1, 3]], "look": "merchant"},
		{"type": "guard", "x": 2, "y": 1, "facing": 2, "look": "stall"},
		{"type": "guard", "x": 4, "y": 4, "facing": 2, "look": "stall"},
	],
	"hoses": [
		{"x": 6, "y": 5, "dir": 3, "period": 3, "phase": 0},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 14,
	"solution": "↓·→↑→·↓↓↓↓←←←←",
}
