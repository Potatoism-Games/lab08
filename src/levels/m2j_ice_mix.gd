extends RefCounted

# 어시장 M2 마지막: 얼음 둘 + 상인 + 좌판 주인.
# 생성기(seed=1206 need=ice,enemy guards=1 cams=1 ice=2 pools=0-1 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서 두세 칸을 오가게 고쳤다.
const DEF := {
	"id": "m2j-ice-mix",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "냉기 통로",
	"tip": "얼음 두 개, 어디서 얼지 골라요.",
	"talk": ["창고 끝이다. 덜덜…"],
	"map": [
		"#######",
		"#.###.#",
		"#.I.S.#",
		"#.###.#",
		"#...I.#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 1], [1, 2]], "look": "merchant"},
		{"type": "guard", "x": 5, "y": 1, "facing": 1, "look": "stall"},
	],
	"requires": ["ice", "enemy"],
	"par": 10,
	"solution": "·→↓↓←·↓←←←",
}
