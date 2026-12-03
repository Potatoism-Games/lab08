extends RefCounted

# 먹물 미끼 혼자 써 보기: 아주 쉬운 방.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "o6k-bait-easy",
	"rules": "octopus",
	"floor": "B5",
	"title": "먹물 심부름",
	"tip": "먹물 쪽으로 보내고, 반대로.",
	"map": [
		"######",
		"#..E.#",
		"#.##.#",
		"#....#",
		"#...S#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [1, 3]]},
	],
	"tubes": 1,
	"requires": ["tube", "ink_bait"],
	"par": 5,
	"solution": "T←↑↑↑←",
}
