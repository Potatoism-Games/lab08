extends RefCounted

# 문어 버전: 연구원 보여 주기: 벽 너머 복도를 왔다 갔다 한다. 시야는 위로 오지 않는다.
const DEF := {
	"id": "o2a-res-show",
	"rules": "octopus",
	"floor": "B2",
	"title": "야간 복도",
	"tip": "연구원은 정해진 길만 왔다 갔다 해요.",
	"teach": "researcher",
	"map": [
		"#######",
		"#S...E#",
		"#.###.#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [3, 3], [4, 3]]},
	],
	"tutorial": true,
	"par": 4,
	"guide": "→→→→",
	"solution": "→→→→",
}
