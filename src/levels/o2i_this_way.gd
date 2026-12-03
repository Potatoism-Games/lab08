extends RefCounted

# 자국 유인 혼자 써 보기 2.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o2i-this-way",
	"rules": "octopus",
	"floor": "B2",
	"title": "저쪽이야",
	"tip": "발자국은 저쪽, 나는 이쪽.",
	"map": [
		"######",
		"#S...#",
		"#~..##",
		"#..###",
		"#..E.#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 2], [2, 3], [2, 4]]},
	],
	"requires": ["water", "lure"],
	"par": 7,
	"solution": "→←↓↓→↓→",
}
