extends RefCounted

# 어시장 M4 첫 방: 냉동 창고는 웅덩이가 없다. 호스 + 먹물 미끼.
# 생성기(seed=1402 need=hose,ink_bait,tube ink=1 guards=1 hoses=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m4a-cold-ink",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "냉동 창고 입구",
	"tip": "먹물 자국으로 상인을 붙잡아 둬요.",
	"talk": ["으으, 여긴 냉동 창고야.", "웅덩이도 꽁꽁 얼었어.", "호스 물만 믿자."],
	"map": [
		"#######",
		"#...E.#",
		"#.##..#",
		"#.##..#",
		"#.....#",
		"#S....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 5], [2, 4]], "look": "merchant"},
	],
	"hoses": [
		{"x": 6, "y": 5, "dir": 3, "period": 2, "phase": 0},
	],
	"tubes": 1,
	"requires": ["hose", "tube", "ink_bait"],
	"par": 11,
	"solution": "↑T→·↓→→→↑↑↑↑",
}
