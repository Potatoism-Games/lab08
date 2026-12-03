extends RefCounted

# 감전 혼자 써 보기.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o7i-dry-spot",
	"rules": "octopus",
	"floor": "B6",
	"title": "마른 바닥",
	"tip": "집게가 칠 때는 마른 바닥에.",
	"map": [
		"######",
		"#E#..#",
		"#T~.~#",
		"#....#",
		"#~~S##",
		"######",
	],
	"guards": [],
	"boss": {"hp": 1, "x": 4, "y": 1},
	"requires": ["lure", "shock"],
	"par": 9,
	"solution": "←↑←·→↑←←↑",
}
