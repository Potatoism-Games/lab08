extends RefCounted

# 어시장 M3: 호스 + 상자 밀기. 상자를 밀면 물줄기도 막힌다.
# 생성기(seed=1303 need=hose,statue,push carts=1 hoses=1 guards=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m3f-hose-box",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "상자 물막이",
	"tip": "상자를 밀어 길을 내요.",
	"map": [
		"#######",
		"#..~S.#",
		"#...O.#",
		"#..####",
		"#..####",
		"#.E..##",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [2, 4]], "look": "merchant"},
	],
	"hoses": [
		{"x": 6, "y": 1, "dir": 3, "period": 2, "phase": 1},
	],
	"requires": ["hose", "statue"],
	"par": 12,
	"solution": "→↓←←↑←←↓↓↓↓→",
}
