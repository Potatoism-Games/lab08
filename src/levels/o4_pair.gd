extends RefCounted

# 문어 버전 1구역 네 번째 방: 연구원 둘. 한 명은 순찰, 한 명은 제자리에서 옆을 본다.
# 물자국으로 유인해야 풀린다 (requires "lure"). 생성기(seed=9 need=lure guards=2)로 뽑은 방.
const DEF := {
	"id": "o4-pair",
	"rules": "octopus",
	"floor": "B1",
	"title": "야간 당직실",
	"tip": "연구원이 둘이에요. 한 명을 물자국으로 끌어내면 다른 한 명의 시야도 달라져요.",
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
		{"type": "aide", "path": [[1, 3], [1, 4], [1, 5]]},
		{"type": "aide", "path": [[2, 4]], "facing": 1},
	],
	"requires": ["water", "lure"],
	"par": 14,
	"solution": "↓←·↑←→↓↑↓·←↓↓↓",
}
