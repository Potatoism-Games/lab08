extends RefCounted

# 먹물 눈가림 혼자 써 보기: 아주 쉬운 방.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "o6j-blind-easy",
	"rules": "octopus",
	"floor": "B5",
	"title": "눈 가리기",
	"tip": "쏘고, 그냥 걸어가요.",
	"map": [
		"######",
		"#S...#",
		"##.#.#",
		"##.#.#",
		"##E..#",
		"######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 1, "facing": 2},
	],
	"tubes": 1,
	"requires": ["tube", "ink_blind"],
	"par": 5,
	"solution": "T→→↓↓↓",
}
