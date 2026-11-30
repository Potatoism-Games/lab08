extends RefCounted

# 문어 버전 1구역 마지막 방: 지금까지 배운 것 섞기 (수분, 유인, 카트, 연구원 둘).
# 물자국과 카트 둘 다 없으면 못 푼다. 생성기(seed=21 need=lure,statue guards=2 carts=1)로 뽑은 방.
const DEF := {
	"id": "o5-center",
	"rules": "octopus",
	"floor": "B1",
	"title": "중앙 수조실",
	"tip": "1구역 마지막 방이에요. 수분, 물자국 유인, 카트를 모두 써야 빠져나갈 수 있어요.",
	"map": [
		"#######",
		"#....S#",
		"#.....#",
		"#E.~O.#",
		"#.....#",
		"#...~##",
		"#..####",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 4], [2, 4]]},
		{"type": "aide", "path": [[2, 1], [2, 2], [2, 3]]},
	],
	"requires": ["water", "lure", "statue"],
	"par": 20,
	"solution": "↓←↓←→→↓←↓←←→→↑↑←↑←↓←",
}
