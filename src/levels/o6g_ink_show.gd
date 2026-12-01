extends RefCounted

# 문어 버전: 먹물 눈가림 보여 주기: 카메라 하나에 먹물을 쏘고 지나간다. 생성기(seed=103 need=ink_blind cams=2)로 뽑은 방.
const DEF := {
	"id": "o6g-ink-show",
	"rules": "octopus",
	"floor": "B4",
	"title": "먹물 발사",
	"tip": "먹물 맞으면 두 턴 동안 앞이 캄캄.",
	"talk": ["화학 실험실… 코가 맵다.", "나한텐 먹물이 있지. 퉤!", "맞으면 한동안 못 볼걸?"],
	"teach": "ink_blind",
	"map": [
		"######",
		"#E...#",
		"#~...#",
		"#....#",
		"#...S#",
		"######",
	],
	"guards": [
		{"type": "guard", "x": 2, "y": 1, "facing": 0},
		{"type": "guard", "x": 1, "y": 3, "facing": 3},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_blind"],
	"tutorial": true,
	"par": 7,
	"guide": "↑↑←←T←←↑",
	"solution": "↑↑←←T←←↑",
}
