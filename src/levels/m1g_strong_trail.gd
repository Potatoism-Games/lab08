extends RefCounted

# 어시장 M1: 자국 세기 복습. 물에서 막 나온 진한 자국(4턴)이어야 상인이 따라온다.
# 생성기(seed=1104 need=lure,wet_timing guards=1 pools=1-2 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m1g-strong-trail",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "진한 발자국",
	"tip": "흠뻑 젖은 자국이 오래 남아요.",
	"map": [
		"#######",
		"#.....#",
		"#.##S.#",
		"#.....#",
		"#.....#",
		"#E...~#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 3], [4, 4], [4, 5]], "look": "merchant"},
	],
	"requires": ["water", "lure", "wet_timing"],
	"par": 10,
	"solution": "↑→↓↓↓↓←←←←",
}
