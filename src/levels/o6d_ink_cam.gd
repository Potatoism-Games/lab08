extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 먹물로 카메라를 가린다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6d-ink-cam",
	"rules": "octopus",
	"floor": "B2",
	"title": "카메라에 먹물",
	"tip": "카메라에도 먹물이 통해요.",
	"map": [
		"######",
		"#S...#",
		"#...~#",
		"#....#",
		"#.#.E#",
		"#.#~##",
		"######",
	],
	"guards": [
		{"facing": 0, "type": "guard", "x": 2, "y": 2},
	],
	"tubes": 1,
	"requires": ["water", "tube"],
	"tutorial": true,
	"par": 8,
	"solution": "·→→↓T←→↓↓",
}
