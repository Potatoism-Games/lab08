extends RefCounted

# 집게 혼자 써 보기 1: 수조 하나.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o7f-claw-come",
	"rules": "octopus",
	"floor": "B6",
	"title": "집게 꾀기",
	"tip": "집게가 수조 옆에 오면, 쾅!",
	"map": [
		"######",
		"#....#",
		"###.E#",
		"##.T.#",
		"#S...#",
		"######",
	],
	"guards": [],
	"boss": {"hp": 1, "x": 3, "y": 4},
	"requires": ["lure"],
	"par": 6,
	"solution": "→→→↑←↑",
}
