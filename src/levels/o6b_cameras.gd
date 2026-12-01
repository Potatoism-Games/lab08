extends RefCounted

# 문어 버전 1구역(B1): 카메라 둘. 두 시야가 비는 때를 맞춘다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6b-cameras",
	"rules": "octopus",
	"floor": "B1",
	"title": "겹친 시야",
	"tip": "둘이 딴 데 볼 때가 기회.",
	"map": [
		"#######",
		"#....~#",
		"#...S.#",
		"#....~#",
		"#.....#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"facing": 1, "type": "guard", "x": 2, "y": 5},
		{"facing": 2, "type": "guard", "x": 3, "y": 4},
	],
	"tubes": 0,
	"requires": ["water", "enemy"],
	"par": 8,
	"solution": "→↓←←←←↓↓",
}
