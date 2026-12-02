extends RefCounted

# 어시장 M1: 고양이 + 웅덩이에서 기다리기.
# 생성기(seed=1101 need=wait,enemy guards=1 look=cat pools=1-2 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m1d-cat-nap",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "웅덩이 낮잠",
	"tip": "물 위에선 기다려도 안 말라요.",
	"talk": ["고양이가 왔다 갔다…", "웅덩이에서 숨죽이고 기다리자."],
	"map": [
		"#######",
		"#....E#",
		"#.....#",
		"##..~.#",
		"#S....#",
		"#...###",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 1], [4, 1]], "look": "cat"},
	],
	"requires": ["water", "wait", "enemy"],
	"par": 8,
	"solution": "→↑→→↑→·↑",
}
