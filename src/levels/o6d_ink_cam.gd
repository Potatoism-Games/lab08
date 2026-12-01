extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 먹물로 카메라를 가린다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6d-ink-cam",
	"rules": "octopus",
	"floor": "B4",
	"title": "렌즈에 먹물",
	"tip": "카메라 렌즈에도 먹혀요.",
	"map": [
		"#######",
		"#....E#",
		"#~#...#",
		"#~##~##",
		"#.##.##",
		"#S....#",
		"#######",
	],
	"guards": [
		{"facing": 0, "type": "guard", "x": 4, "y": 1},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_blind"],
	"par": 9,
	"solution": "→→→↑↑T↑↑→↑",
}
