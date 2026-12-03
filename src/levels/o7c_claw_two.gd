extends RefCounted

# 문어 버전: 집게 혼자 써 보기: 수조 둘, 체력 2. 무작위 생성 + 솔버로 고른 방.
const DEF := {
	"id": "o7c-claw-two",
	"rules": "octopus",
	"floor": "B6",
	"title": "수조 두 개",
	"tip": "집게를 수조 옆에 앉혀 놓고 깨기.",
	"map": [
		"#######",
		"#....~#",
		"#.....#",
		"#.TT.~#",
		"#...S.#",
		"#E#####",
		"#######",
	],
	"guards": [],
	"boss": {"x": 3, "y": 4, "hp": 2},
	"requires": ["lure"],
	"par": 10,
	"solution": "↑↑←↓←←↓→↓↓",
}
