extends RefCounted

# 어시장 M5: 좌판 주인 둘 + 먹물 눈가림.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "m5i-dock-lens",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "두 쌍의 눈",
	"tip": "한쪽 눈만 가려도 길이 생겨요.",
	"talk": ["눈이 두 쌍이야…", "먹물로 한 쌍은 가리자."],
	"map": [
		"#######",
		"#..E.##",
		"#.....#",
		"#####.#",
		"####.I#",
		"#S....#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 5, "y": 5, "facing": 3, "look": "stall"},
		{"type": "guard", "x": 1, "y": 2, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 4, "y": 3, "dir": 0, "period": 4, "phase": 0},
	],
	"tubes": 1,
	"requires": ["ice", "tube", "ink_blind"],
	"par": 13,
	"solution": "→→→↑·→·↑T↓↑←↑←",
}
