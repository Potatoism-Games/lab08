extends RefCounted

# 도전 방 (별을 모으면 열림). 어시장: 좌판 주인 둘 + 상인 + 호스 + 얼음 + 유인. 2026-12-04, 생성기로 뽑은 방.
const DEF := {
	"id": "x-night-stalls",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "밤샘 좌판",
	"tip": "물줄기 박자에 맞춰 움직여요.",
	"needStars": 180,
	"map": [
		"#######",
		"#..S..#",
		"#.....#",
		"#.#...#",
		"#.#I..#",
		"#...IE#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [4, 2], [5, 2]], "look": "merchant"},
		{"type": "guard", "x": 3, "y": 3, "facing": 1, "look": "stall"},
		{"type": "guard", "x": 5, "y": 3, "facing": 3, "look": "stall"},
	],
	"hoses": [
		{"x": 2, "y": 0, "dir": 2, "period": 4, "phase": 0},
	],
	"requires": ["hose", "ice", "lure"],
	"par": 17,
	"solution": "→←←·↓←↑→·→→↓↓↓↓·→",
}
