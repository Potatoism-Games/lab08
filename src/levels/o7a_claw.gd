extends RefCounted

# 문어 버전 2구역 보스 전 연습: 집게와 수조 하나 (명세 9-B). 체력 1.
const DEF := {
	"id": "o7a-claw",
	"rules": "octopus",
	"floor": "B6",
	"title": "천장의 집게",
	"tip": "집게는 물자국을 내리쳐요. 수조 옆으로 꾀어서 쾅.",
	"talk": ["천장에서 뭔가 내려온다…", "저 집게… 타코야끼 집게잖아!!", "물자국을 노리네? 수조 옆으로 꾀자."],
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
