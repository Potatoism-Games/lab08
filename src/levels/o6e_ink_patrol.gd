extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 순찰 연구원 앞에 먹물.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6e-ink-patrol",
	"rules": "octopus",
	"floor": "B2",
	"title": "먹물과 순찰",
	"tip": "다가오는 연구원에게 먹물을 쏴요.",
	"map": [
		"#######",
		"##.S..#",
		"##....#",
		"#.....#",
		"#..~~.#",
		"#E#..##",
		"#######",
	],
	"guards": [
		{"path": [[4, 2], [5, 2]], "type": "aide"},
	],
	"tubes": 1,
	"requires": ["water", "tube"],
	"tutorial": true,
	"par": 7,
	"solution": "T→↓↓↓←←↓",
}
