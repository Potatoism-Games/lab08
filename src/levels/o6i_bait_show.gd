extends RefCounted

# 문어 버전: 먹물 미끼 보여 주기: 먹물을 연구원 옆에 던지면 자국을 보고 따라간다. 생성기(seed=6 need=ink_bait)로 뽑은 방.
const DEF := {
	"id": "o6i-bait-show",
	"rules": "octopus",
	"floor": "B5",
	"title": "먹물 미끼",
	"tip": "먹물 자국도 연구원이 따라와요.",
	"talk": ["먹물 냄새로도 낚이려나?"],
	"teach": "ink_bait",
	"map": [
		"######",
		"#S...#",
		"#~...#",
		"#..~.#",
		"#...E#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [2, 4]]},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"tutorial": true,
	"par": 7,
	"guide": "↓↓↓T↑→→→",
	"solution": "↓↓↓T↑→→→",
}
