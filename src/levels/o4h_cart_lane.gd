extends RefCounted

# 카트 섞기: 11수 방과 15수 방 사이의 디딤돌.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o4h-cart-lane",
	"rules": "octopus",
	"floor": "B3",
	"title": "길막이",
	"tip": "순찰하는 길목에 카트를 쏙.",
	"map": [
		"#######",
		"#..E#.#",
		"#.###.#",
		"#..~.O#",
		"#.###.#",
		"#...S.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 2], [5, 1]]},
	],
	"requires": ["water", "statue"],
	"par": 12,
	"solution": "→↑·↑←←←←↑↑→→",
}
