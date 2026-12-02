extends RefCounted

# 어시장 M3: 호스 혼자 써 보기 + 순찰 상인.
# 생성기(seed=1301 need=hose guards=1 hoses=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m3d-hose-solo",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "물줄기 기다리기",
	"tip": "물줄기가 올 칸에서 기다려요.",
	"map": [
		"#######",
		"##...S#",
		"##.##.#",
		"#.....#",
		"##.##.#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 5], [2, 4], [2, 3], [2, 2]], "look": "merchant"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 4, "phase": 2},
	],
	"requires": ["hose"],
	"par": 9,
	"solution": "↓↓↓↓←←·←←",
}
