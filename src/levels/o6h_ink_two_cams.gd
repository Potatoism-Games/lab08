extends RefCounted

# 문어 버전: 먹물 눈가림 혼자 써 보기: 카메라 둘. 생성기(seed=103 need=ink_blind cams=2)로 뽑은 방.
const DEF := {
	"id": "o6h-ink-two-cams",
	"rules": "octopus",
	"floor": "B4",
	"title": "카메라 둘에 먹물",
	"tip": "먼저 볼 카메라에 먹물을 쏴요.",
	"map": [
		"######",
		"#S...#",
		"#..~.#",
		"#...~#",
		"#...E#",
		"######",
	],
	"guards": [
		{"type": "guard", "x": 1, "y": 3, "facing": 1},
		{"type": "guard", "x": 2, "y": 2, "facing": 0},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_blind"],
	"par": 7,
	"solution": "T↓→→↓↓↓→",
}
