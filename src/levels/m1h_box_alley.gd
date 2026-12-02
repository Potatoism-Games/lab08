extends RefCounted

# 어시장 M1 마지막: 상인 + 좌판 주인 + 상자 밀기.
# 생성기(seed=1105 need=statue,push,enemy guards=1 cams=1 carts=1 pools=1-2 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m1h-box-alley",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "상자 더미",
	"tip": "상자로 눈을 가리고 지나가요.",
	"talk": ["골목 끝이다. 상자 뒤에 숨자."],
	"map": [
		"#######",
		"#E....#",
		"#..O..#",
		"#....~#",
		"###...#",
		"##..S.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 1], [2, 2], [2, 3]], "look": "merchant"},
		{"type": "guard", "x": 3, "y": 5, "facing": 3, "look": "stall"},
	],
	"requires": ["water", "statue", "enemy"],
	"par": 10,
	"solution": "↑↑·→↑←←↑←←",
}
