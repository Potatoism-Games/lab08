extends RefCounted

# 문어 버전: 감전 보여 주기: 감전이 없으면 더 짧게 풀린다. 무작위 생성 + 솔버로 고른 방.
const DEF := {
	"id": "o7d-shock-show",
	"rules": "octopus",
	"floor": "B5",
	"title": "젖은 바닥",
	"tip": "집게가 물을 치면, 이어진 물이 전부 찌릿.",
	"talk": ["바닥이 다 물이야… 왠지 불안해.", "집게가 물을 치면… 찌릿하겠지?"],
	"teach": "shock",
	"map": [
		"#######",
		"#.....#",
		"#...~.#",
		"#.~.T.#",
		"#T~..S#",
		"#E#####",
		"#######",
	],
	"guards": [],
	"boss": {"x": 4, "y": 4, "hp": 2},
	"requires": ["lure", "shock"],
	"tutorial": true,
	"par": 13,
	"guide": "↑↑←↓←↓←←→↓←←↓",
	"solution": "↑↑←↓←↓←←→↓←←↓",
}
