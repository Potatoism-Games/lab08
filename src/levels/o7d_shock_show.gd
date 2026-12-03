extends RefCounted

# 문어 버전: 감전 보여 주기: 감전이 없으면 더 짧게 풀린다. 무작위 생성 + 솔버로 고른 방.
const DEF := {
	"id": "o7d-shock-show",
	"rules": "octopus",
	"floor": "B5",
	"title": "젖은 바닥",
	"tip": "물이 어디까지 이어졌는지 보고 들어가요.",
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
	"par": 13,
	"solution": "↑↑←↓←↓←←→↓←←↓",
}
