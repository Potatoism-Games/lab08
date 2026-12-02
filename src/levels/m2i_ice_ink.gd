extends RefCounted

# 어시장 M2: 얼음 + 먹물.
# 생성기(seed=1205 need=ice,tube ink=1 guards=1 ice=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m2i-ice-ink",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "얼음과 먹물",
	"tip": "얼음으로 채우고 먹물로 길을 열어요.",
	"map": [
		"#######",
		"#E....#",
		"#....I#",
		"#..##.#",
		"#####S#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [2, 2]], "look": "merchant"},
	],
	"tubes": 1,
	"requires": ["ice", "tube"],
	"par": 9,
	"solution": "↑↑·←←T←↑←←",
}
