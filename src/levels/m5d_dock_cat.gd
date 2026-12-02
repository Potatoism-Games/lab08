extends RefCounted

# 어시장 M5: 고양이 + 좌판 주인 + 호스 + 얼음.
# 생성기(seed=3504 need=hose,ice,enemy guards=1 look=cat cams=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m5d-dock-cat",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "생선 지키는 고양이",
	"tip": "얼음에서 시작하는 타이밍이 중요해요.",
	"map": [
		"#######",
		"##.E..#",
		"##.##.#",
		"##....#",
		"#####.#",
		"#SI...#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 2], [2, 3]], "look": "cat"},
		{"type": "guard", "x": 3, "y": 3, "facing": 2, "look": "stall"},
	],
	"hoses": [
		{"x": 5, "y": 6, "dir": 0, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 12,
	"solution": "→·→→→↑·↑↑↑←←",
}
