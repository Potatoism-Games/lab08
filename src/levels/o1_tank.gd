extends RefCounted

# 문어 버전 1구역 첫 방: 수분 규칙만 가르친다 (docs/octopus/02-RULES-SPEC.md 4절)
const DEF := {
	"id": "o1-tank",
	"rules": "octopus",
	"floor": "B1",
	"title": "08번 수조",
	"tip": "웅덩이 두 개, 둘 다 들러야 버텨요.",
	"talk": ["멀다… 중간에 한 번 더 적셔야 돼."],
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
	"tutorial": true,
	"par": 16,
	"solution": "→→→→↓↓←←←←↓↓→→→→",
}
