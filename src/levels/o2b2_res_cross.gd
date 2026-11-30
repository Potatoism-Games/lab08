extends RefCounted

# 문어 버전: 연구원 혼자 써 보기: 등을 돌릴 때 지나간다. 생성기(seed=61 need=enemy w=7 h=6)로 뽑은 방.
const DEF := {
	"id": "o2b2-res-cross",
	"rules": "octopus",
	"floor": "B2",
	"title": "엇갈린 길",
	"tip": "연구원이 등을 돌릴 때 지나가요.",
	"map": [
		"#######",
		"#...S.#",
		"#...#~#",
		"#...#.#",
		"#E..~.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [1, 3]]},
	],
	"requires": ["water", "enemy"],
	"par": 8,
	"solution": "→↓↓↓←←←←",
}
