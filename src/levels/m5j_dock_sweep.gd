extends RefCounted

# 어시장 M5: 호스로 자국 지우기 (안 지우면 더 오래 걸린다).
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "m5j-dock-sweep",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "쓸린 자국",
	"tip": "물줄기가 자국을 쓸어 간 다음에.",
	"map": [
		"#######",
		"##.##E#",
		"##....#",
		"###I..#",
		"#.....#",
		"#S#...#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 4], [4, 3], [4, 2]], "look": "merchant"},
	],
	"hoses": [
		{"x": 4, "y": 1, "dir": 2, "period": 2, "phase": 1},
	],
	"requires": ["hose", "ice", "hose_erase"],
	"par": 13,
	"solution": "↑→→↑·↓↓→→↑↑↑↑",
}
