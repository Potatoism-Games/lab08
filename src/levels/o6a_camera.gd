extends RefCounted

# 문어 버전 1구역(B1): 첫 적. 감시 카메라는 움직이지 않고 매 턴 시계방향으로 돈다. 등을 돌릴 때 지나간다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6a-camera",
	"rules": "octopus",
	"floor": "B1",
	"title": "CCTV 앞",
	"tip": "등 돌린 틈에 지나가기.",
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
		{"facing": 1, "type": "guard", "x": 2, "y": 4},
	],
	"tubes": 0,
	"requires": ["water", "enemy"],
	"par": 8,
	"solution": "→→→↓↓↓↓←",
}
