extends RefCounted

# 도전 방 (별을 모으면 열림). 연구소: 카메라 + 연구원 + 먹물 + 자국 유인. 2026-12-04, 생성기로 뽑은 방.
const DEF := {
	"id": "x-watch-room",
	"rules": "octopus",
	"floor": "B5",
	"title": "감시실",
	"tip": "렌즈도 발소리도, 한 번씩만 속여요.",
	"needStars": 210,
	"map": [
		"#######",
		"#~###.#",
		"#..#.E#",
		"#..~..#",
		"#.##..#",
		"#.S...#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 3], [4, 3]]},
		{"type": "guard", "x": 4, "y": 2, "facing": 1},
	],
	"tubes": 1,
	"requires": ["water", "tube", "lure"],
	"par": 18,
	"solution": "←↑↑·↑↑↓↓T→·→→→↓→·↑↑",
}
