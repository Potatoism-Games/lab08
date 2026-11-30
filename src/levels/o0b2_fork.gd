extends RefCounted

# 문어 버전: 물 혼자 써 보기: 두 길 중 물이 있는 쪽을 골라야 한다.
const DEF := {
	"id": "o0b2-fork",
	"rules": "octopus",
	"floor": "B1",
	"title": "두 갈래 길",
	"tip": "물이 있는 길로 가요.",
	"map": [
		"#######",
		"#S...~#",
		"#.###.#",
		"#.###.#",
		"#....E#",
		"#######",
	],
	"guards": [],
	"requires": ["water"],
	"par": 7,
	"solution": "→→→→↓↓↓",
}
