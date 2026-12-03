extends RefCounted

# 카트로 시야 막기 혼자 써 보기.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o4g-cart-shield",
	"rules": "octopus",
	"floor": "B3",
	"title": "카트 방패",
	"tip": "카트를 밀어 시선을 끊어요.",
	"map": [
		"######",
		"#.S.~#",
		"#.#O.#",
		"#....#",
		"####E#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 3], [3, 3], [2, 3]]},
	],
	"requires": ["statue", "enemy"],
	"par": 6,
	"solution": "→·↓→↓↓",
}
