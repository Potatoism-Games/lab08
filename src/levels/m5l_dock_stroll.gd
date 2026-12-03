extends RefCounted

# 어시장 M5: 고양이 + 물자국 유인.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "m5l-dock-stroll",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "고양이 산책",
	"tip": "발자국으로 고양이를 멀리 보내요.",
	"talk": ["야옹아, 저쪽이야 저쪽."],
	"map": [
		"#######",
		"#E#..##",
		"#.#..##",
		"#....##",
		"#.#..##",
		"#I...S#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 3], [3, 4], [3, 5]], "look": "cat"},
	],
	"hoses": [
		{"x": 4, "y": 6, "dir": 0, "period": 3, "phase": 1},
	],
	"requires": ["hose", "lure"],
	"par": 14,
	"solution": "←↑↑↑↑←→↓↓←←←↑↑",
}
