extends RefCounted

# 문어 버전: 먹물 눈가림 혼자 써 보기: 카메라 둘. 생성기(seed=103 need=ink_blind cams=2)로 뽑은 방.
const DEF := {
	"id": "o6h-ink-two-cams",
	"rules": "octopus",
	"floor": "B4",
	"title": "두 대, 한 발",
	"tip": "먼저 돌아볼 카메라부터.",
	"map": [
		"######",
		"#..~.#",
		"#E.#.#",
		"#..#.#",
		"##.#~#",
		"#~..S#",
		"######",
	],
	"guards": [
		{"facing": 2, "type": "guard", "x": 1, "y": 1},
		{"facing": 1, "type": "guard", "x": 2, "y": 3},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_blind"],
	"par": 10,
	"solution": "↑↑↑↑←·T←←↓←",
}
