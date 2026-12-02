extends RefCounted

# 어시장 M4: 고양이 + 호스 + 얼음.
# 생성기(seed=3401 need=hose,ice,enemy guards=1 look=cat hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m4c-cold-cat",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "냉동 고양이",
	"tip": "고양이가 위로 갈 때 아래로 가요.",
	"talk": ["이 추운 데서 고양이가 뭘 해…"],
	"map": [
		"#######",
		"#....S#",
		"#...#.#",
		"#E..#.#",
		"#...#.#",
		"#I....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 2], [2, 1]], "look": "cat"},
	],
	"hoses": [
		{"x": 4, "y": 2, "dir": 3, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 11,
	"solution": "←←↓↓↓↓←←·↑↑",
}
