extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 카메라 둘. 두 시야가 비는 때를 맞춘다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6b-cameras",
	"rules": "octopus",
	"floor": "B2",
	"title": "카메라 두 대",
	"tip": "두 카메라가 다른 데를 볼 때 가요.",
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
	"requires": ["water"],
	"tutorial": true,
	"par": 8,
	"solution": "→↓←←←←↓↓",
}
