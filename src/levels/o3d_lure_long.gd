extends RefCounted

# 문어 버전: 자국 세기 혼자 써 보기: 물에 들른 뒤의 진한 자국이 있어야 꾀어낸다. 생성기(seed=97 need=lure w=7 h=7)로 뽑은 방.
const DEF := {
	"id": "o3d-lure-long",
	"rules": "octopus",
	"floor": "B2",
	"title": "진한 발자국",
	"tip": "웅덩이 들렀다가 일부러 흘리고 가요.",
	"map": [
		"#######",
		"#.~.~E#",
		"#.....#",
		"#.....#",
		"#S.~#.#",
		"##....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 3], [3, 2], [3, 1]]},
	],
	"requires": ["water", "lure", "wet_timing"],
	"par": 14,
	"solution": "↑→↓·→↓←↑↑↑↑→→→",
}
