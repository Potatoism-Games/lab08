extends RefCounted

# 문어 버전: 카트 밀기 혼자 써 보기: 카트를 밀어야 아래 길로 갈 수 있다.
const DEF := {
	"id": "o4b-push",
	"rules": "octopus",
	"floor": "B3",
	"title": "좁은 통로",
	"tip": "카트를 밀어 길을 내요.",
	"map": [
		"#######",
		"#S.O.##",
		"###.#E#",
		"###~..#",
		"#######",
	],
	"guards": [],
	"requires": ["water"],
	"par": 7,
	"solution": "→→↓↓→→↑",
}
