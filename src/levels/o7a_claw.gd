extends RefCounted

# 문어 버전 2구역 보스 전 연습: 집게와 수조 하나 (명세 9-B). 체력 1.
const DEF := {
	"id": "o7a-claw",
	"rules": "octopus",
	"floor": "B5",
	"title": "집게 연습",
	"tip": "집게는 물자국을 내려쳐요. 수조 옆에 끌어다 놓고 수조를 깨요.",
	"teach": "claw",
	"map": [
		"#######",
		"#.....#",
		"#T.S..#",
		"#.....#",
		"#..~..#",
		"###E###",
		"#######",
	],
	"guards": [],
	"boss": {"hp": 1, "x": 5, "y": 4},
	"requires": ["lure"],
	"tutorial": true,
	"par": 8,
	"guide": "←↓←↑→→↓↓",
	"solution": "←↓←↑→→↓↓",
}
