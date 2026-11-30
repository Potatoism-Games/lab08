extends RefCounted

# 문어 버전: 카트 혼자 써 보기. 생성기(seed=81 need=statue carts=1 w=6 h=6)로 뽑은 방.
const DEF := {
	"id": "o4d-cart-shelf",
	"rules": "octopus",
	"floor": "B3",
	"title": "선반 사이",
	"tip": "카트로 눈을 가리고 지나가요.",
	"map": [
		"######",
		"#...E#",
		"#.~O.#",
		"#....#",
		"#S...#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 2]], "facing": 1},
	],
	"requires": ["statue"],
	"par": 6,
	"solution": "↑→→→↑↑",
}
