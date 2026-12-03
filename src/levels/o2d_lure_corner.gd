extends RefCounted

# 문어 버전: 유인 혼자 써 보기. 생성기(seed=32 need=lure w=7 h=6)로 뽑은 방.
const DEF := {
	"id": "o2d-lure-corner",
	"rules": "octopus",
	"floor": "B3",
	"title": "모퉁이 미끼",
	"tip": "발자국으로 저쪽까지 꾀어내기.",
	"map": [
		"#######",
		"##.~#.#",
		"#.~.#E#",
		"#.....#",
		"#S..#.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 3], [4, 3], [5, 3]]},
	],
	"requires": ["water", "lure"],
	"par": 9,
	"solution": "↑↑→→·↓→→↑",
}
