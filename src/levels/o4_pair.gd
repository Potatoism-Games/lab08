extends RefCounted

# 문어 버전 1구역 네 번째 방: 연구원 둘. 한 명은 순찰, 한 명은 제자리에서 옆을 본다.
# 물자국으로 유인해야 풀린다 (requires "lure"). 생성기(seed=9 need=lure guards=2)로 뽑은 방.
# 2026-12-04: 도전 방으로 열리게 되면서, 서 있기만 하던 연구원도 순찰하게 바꿨다.
const DEF := {
	"id": "o4-pair",
	"rules": "octopus",
	"floor": "B3",
	"title": "야간 당직실",
	"tip": "연구원이 둘이에요.",
	"needStars": 30,
	"map": [
		"#######",
		"#...~.#",
		"#..S###",
		"#.~.###",
		"#..~###",
		"#.#####",
		"#E#####",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 3], [1, 2], [1, 1]]},
		{"type": "aide", "path": [[2, 4], [2, 3], [2, 2]]},
	],
	"requires": ["water", "lure"],
	"par": 15,
	"solution": "↓·↑↑→←←→↓↓↓←←↓↓",
}
