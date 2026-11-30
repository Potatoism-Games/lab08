extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 감시 카메라 첫 방. 카메라가 등을 돌릴 때 지나간다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6a-camera",
	"rules": "octopus",
	"floor": "B2",
	"title": "감시 카메라",
	"tip": "카메라는 매 턴 시계방향으로 돌아요.",
	"map": [
		"######",
		"#S...#",
		"#....#",
		"#.~..#",
		"#...~#",
		"#..E.#",
		"######",
	],
	"guards": [
		{"type": "guard", "x": 2, "y": 4, "facing": 1},
	],
	"tubes": 0,
	"requires": ["water"],
	"tutorial": true,
	"par": 8,
	"solution": "→→→↓↓↓↓←",
}
