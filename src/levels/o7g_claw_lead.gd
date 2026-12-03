extends RefCounted

# 집게 혼자 써 보기 2: 수조 하나.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o7g-claw-lead",
	"rules": "octopus",
	"floor": "B5",
	"title": "집게 산책",
	"tip": "발자국으로 집게를 데려와요.",
	"map": [
		"######",
		"#E#.##",
		"#.#.##",
		"#...~#",
		"#.T~S#",
		"######",
	],
	"guards": [],
	"boss": {"hp": 1, "x": 2, "y": 3},
	"requires": ["lure"],
	"par": 9,
	"solution": "↑←←←↓→↑↑↑",
}
