extends RefCounted

# 먹물 한 발이 눈가림과 미끼를 모두 해야 하는 방.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "o6l-ink-both",
	"rules": "octopus",
	"floor": "B5",
	"title": "한 발 두 몫",
	"tip": "가리기도 하고, 꾀기도 하고.",
	"map": [
		"#######",
		"#....##",
		"####~E#",
		"####.##",
		"#S.#.##",
		"#...~.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 5], [2, 5], [3, 5]]},
		{"type": "guard", "x": 3, "y": 1, "facing": 0},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_blind", "ink_bait"],
	"par": 10,
	"solution": "T↓→·↓→→↑↑↑→",
}
