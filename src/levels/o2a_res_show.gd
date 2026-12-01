extends RefCounted

# 문어 버전: 연구원 보여 주기: 벽 너머 복도를 왔다 갔다 한다. 시야는 위로 오지 않는다.
const DEF := {
	"id": "o2a-res-show",
	"rules": "octopus",
	"floor": "B2",
	"title": "야간 복도",
	"tip": "연구원은 정해진 길만 왔다 갔다 해요.",
	"talk": ["계단 아래는 더 어둡네…", "연구원: 반죽은 다 됐고, 문어만 찾자.", "히익. 저 사람들 진심이야…"],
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
