extends RefCounted

# 어시장 M1: 고양이 + 먹물 미끼.
# 생성기(seed=1103 need=ink_bait,tube guards=1 look=cat ink=1 pools=1-2 w=7 h=7 noback=1 maxwait=1).
const DEF := {
	"id": "m1f-cat-bait",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "먹물 생선",
	"tip": "먹물 자국으로 고양이를 꾀어요.",
	"talk": ["고양이는 냄새에 약하지.", "먹물 냄새로 저쪽에 붙잡아 두자."],
	"map": [
		"#######",
		"#...~.#",
		"#..~.S#",
		"#..##.#",
		"#.....#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 1], [2, 2]], "look": "cat"},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"par": 8,
	"solution": "T←←←←↓↓↓←",
}
