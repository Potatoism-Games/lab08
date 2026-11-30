extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 먹물 첫 방. 길목을 막은 연구원에게 먹물을 쏴 앞을 못 보게 한다.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
const DEF := {
	"id": "o6c-ink",
	"rules": "octopus",
	"floor": "B2",
	"title": "먹물",
	"tip": "먹물을 쏘면 2턴 동안 못 봐요.",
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
	"requires": ["water", "tube"],
	"tutorial": true,
	"par": 7,
	"solution": "→→→T↓↓↓↓",
}
