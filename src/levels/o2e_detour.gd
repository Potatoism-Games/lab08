extends RefCounted

# 연구원 혼자 써 보기 1: 순찰하는 길을 피해 돌아간다.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o2e-detour",
	"rules": "octopus",
	"floor": "B2",
	"title": "돌아가기",
	"tip": "순찰하는 길 말고, 옆길로.",
	"map": [
		"######",
		"#...E#",
		"#S##.#",
		"#.~..#",
		"#.##.#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 1], [2, 1], [1, 1]]},
	],
	"requires": ["enemy"],
	"par": 6,
	"solution": "↓→→→↑↑",
}
