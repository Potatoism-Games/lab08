extends RefCounted

# 도전 방 (별을 모으면 열림). 연구소: 먹물 + 자국 유인 + 연구원 둘. 2026-12-04, 생성기로 뽑은 방.
const DEF := {
	"id": "x-one-drop",
	"rules": "octopus",
	"floor": "B5",
	"title": "한 방울",
	"tip": "먹물은 한 방울, 발자국은 여럿.",
	"needStars": 120,
	"map": [
		"#######",
		"#~.S..#",
		"#.###.#",
		"#.##..#",
		"#.##..#",
		"#E...~#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 3], [1, 4]]},
		{"type": "aide", "path": [[2, 5], [3, 5], [4, 5]]},
	],
	"tubes": 1,
	"requires": ["water", "tube", "lure"],
	"par": 16,
	"solution": "→→↓↓↓↓·T←←↑→↓←←←←",
}
