extends RefCounted

# 자국 세기 혼자 써 보기.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o3f-wet-start",
	"rules": "octopus",
	"floor": "B3",
	"title": "촉촉한 발",
	"tip": "지금이 제일 촉촉해요. 바로 찍기!",
	"map": [
		"#######",
		"#....E#",
		"#..#.~#",
		"#~..#.#",
		"#S..#.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [2, 2], [2, 1]]},
	],
	"requires": ["water", "lure", "wet_timing"],
	"par": 9,
	"solution": "→←↑↑↑→→→→",
}
