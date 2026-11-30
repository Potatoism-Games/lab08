extends RefCounted

# 문어 버전 B4: 먹물 미끼 혼자 써 보기. 길목의 연구원이 먹물 자국을 보고 따라가 길이 열린다 (먹물 자국이 없으면 못 품).
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6c-ink",
	"rules": "octopus",
	"floor": "B4",
	"title": "길목의 연구원",
	"tip": "먹물로 연구원을 길목에서 떼어 내요.",
	"map": [
		"#######",
		"#.S...#",
		"#..#.~#",
		"#~.##~#",
		"##...E#",
		"#######",
	],
	"guards": [
		{"facing": 1, "path": [[2, 4]], "type": "aide"},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"par": 7,
	"solution": "→→→T↓↓↓↓",
}
