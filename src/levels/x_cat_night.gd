extends RefCounted

# 도전 방 (별을 모으면 열림). 어시장: 고양이 유인 + 호스 + 얼음. 2026-12-04, 생성기로 뽑은 방.
const DEF := {
	"id": "x-cat-night",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "고양이 밤길",
	"tip": "고양이가 어디까지 따라올지 세어 봐요.",
	"needStars": 60,
	"map": [
		"#######",
		"#.I...#",
		"#S....#",
		"#.....#",
		"#.....#",
		"#....E#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 4], [4, 4], [5, 4]], "look": "cat"},
		{"type": "guard", "x": 5, "y": 3, "facing": 2, "look": "stall"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 2, "phase": 1},
	],
	"requires": ["hose", "ice", "lure"],
	"par": 15,
	"solution": "↓↓↑→↑↑··→→↓↓↓→↓",
}
