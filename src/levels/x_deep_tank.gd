extends RefCounted

# 도전 방 (별을 모으면 열림). 연구소: 집게 + 감전, 수조 둘. 2026-12-04, 생성기로 뽑은 방.
const DEF := {
	"id": "x-deep-tank",
	"rules": "octopus",
	"floor": "B6",
	"title": "깊은 수조",
	"tip": "어느 수조부터 깰지 먼저 정해요.",
	"needStars": 240,
	"map": [
		"#######",
		"#..~~.#",
		"#.T~#S#",
		"#~...T#",
		"#.....#",
		"#.E...#",
		"#######",
	],
	"guards": [],
	"boss": {"hp": 2, "x": 1, "y": 5},
	"requires": ["water", "lure", "shock"],
	"par": 20,
	"solution": "↑←←←←↓↓→→↑←↓→↓→↑↓←←←",
}
