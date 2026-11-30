extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 순찰 연구원 앞에 먹물.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6e-ink-patrol",
	"rules": "octopus",
	"floor": "B4",
	"title": "먹물과 순찰",
	"tip": "먹물 자국 쪽으로 연구원을 보내요.",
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
	"requires": ["water", "tube", "ink_bait"],
	"par": 7,
	"solution": "T→↓↓↓←←↓",
}
