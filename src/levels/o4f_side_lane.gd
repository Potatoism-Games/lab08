extends RefCounted

# 카트 밀기 혼자 써 보기 2: 연구원이 지키는 길 대신 카트 길로.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o4f-side-lane",
	"rules": "octopus",
	"floor": "B4",
	"title": "옆길 열기",
	"tip": "카트를 밀면 새 길이 생겨요.",
	"map": [
		"######",
		"#.SO.#",
		"#.#.##",
		"#~#.##",
		"#E..##",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 1], [1, 2]]},
	],
	"requires": ["push", "enemy"],
	"par": 6,
	"solution": "→↓↓↓←←",
}
