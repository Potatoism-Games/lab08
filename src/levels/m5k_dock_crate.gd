extends RefCounted

# 어시장 M5: 상자 밀기.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "m5k-dock-crate",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "나무 상자",
	"tip": "상자를 밀어 상인 눈을 막아요.",
	"map": [
		"#######",
		"#E##..#",
		"#...OI#",
		"#....S#",
		"#.....#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 2], [3, 2]], "look": "merchant"},
		{"type": "guard", "x": 2, "y": 4, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 6, "y": 5, "dir": 3, "period": 4, "phase": 3},
	],
	"requires": ["hose", "ice", "statue"],
	"par": 14,
	"solution": "↑·←↓←↓↓←←↑↑·↑↑",
}
