extends RefCounted

# 도전 방 (별을 모으면 열림). 어시장: 상자 + 호스 + 얼음. 2026-12-04, 생성기로 뽑은 방.
const DEF := {
	"id": "x-crate-yard",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "상자 야적장",
	"tip": "상자를 어디 둘지 먼저 정해요.",
	"needStars": 90,
	"map": [
		"#######",
		"#.#..E#",
		"#.#...#",
		"#.O...#",
		"#.....#",
		"#.SI..#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [4, 2], [5, 2]], "look": "merchant"},
		{"type": "guard", "x": 1, "y": 1, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 1, "y": 6, "dir": 0, "period": 3, "phase": 0},
	],
	"requires": ["hose", "ice", "statue"],
	"par": 16,
	"solution": "↑·←↑→→·↓↓·↑→↑↑→↑",
}
