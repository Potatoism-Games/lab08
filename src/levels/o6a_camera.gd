extends RefCounted

# 문어 버전 1구역(B1): 첫 적. 감시 카메라는 움직이지 않고 매 턴 시계방향으로 돈다. 등을 돌릴 때 지나간다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6a-camera",
	"rules": "octopus",
	"floor": "B1",
	"title": "감시 카메라",
	"tip": "노란 칸은 카메라 눈이에요. 매 턴 돌아요.",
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
