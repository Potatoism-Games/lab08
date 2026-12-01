extends RefCounted

# 문어 버전 1구역 세 번째 방: 실험 카트로 연구원의 시야를 가린다.
# 카트를 빼면 못 푼다 (requires "statue"). 생성기(seed=5 need=statue carts=1)로 뽑은 방.
const DEF := {
	"id": "o3-cart",
	"rules": "octopus",
	"floor": "B3",
	"title": "장비 보관실",
	"tip": "카트 뒤로 살금살금.",
	"talk": ["카트 위에 저거… 소스 통이야?!"],
	"map": [
		"#######",
		"#S~.###",
		"##..###",
		"##..~.#",
		"##..O.#",
		"###...#",
		"#.E...#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"path": [[2, 4], [3, 4]], "type": "aide"},
	],
	"requires": ["water", "statue"],
	"par": 15,
	"solution": "→→↓↓→→↓·←↑↓↓↓←←",
}
