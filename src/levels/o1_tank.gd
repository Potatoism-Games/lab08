extends RefCounted

# 문어 버전 1구역 첫 방: 수분 규칙만 가르친다 (docs/octopus/02-RULES-SPEC.md 4절)
const DEF := {
	"id": "o1-tank",
	"rules": "octopus",
	"floor": "B1",
	"title": "08번 수조",
	"tip": "움직일 때마다 수분이 1씩 줄어요. 0이 되면 말라 버려요. 물 칸에 들어가면 다시 가득 차요. 몸이 젖어 있을수록 물자국이 오래 남아요.",
	"map": [
		"#######",
		"#S...~#",
		"#####.#",
		"#~....#",
		"#.#####",
		"#....E#",
		"#######",
	],
	"guards": [],
	"requires": ["water"],
	"par": 16,
	"tutorial": true,
	"solution": "→→→→↓↓←←←←↓↓→→→→",
}
