extends RefCounted

# 어시장 M4: 얼음 + 상자 밀기 + 호스 + 순찰 상인.
# 생성기(seed=1403 need=ice,statue,push carts=1 ice=1 hoses=1 guards=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m4g-cold-box",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "얼린 상자",
	"tip": "상자를 밀어야 길이 열려요.",
	"talk": ["상자가 얼음에 붙었나? 아니, 밀린다!"],
	"map": [
		"#######",
		"#I....#",
		"#.O..S#",
		"#...#.#",
		"#...#.#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 3], [2, 3], [1, 3]], "look": "merchant"},
	],
	"hoses": [
		{"x": 2, "y": 6, "dir": 0, "period": 2, "phase": 0},
	],
	"requires": ["ice", "statue"],
	"par": 13,
	"solution": "←←↑←←··→↓←↓↓↓",
}
