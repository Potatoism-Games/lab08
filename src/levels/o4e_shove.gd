extends RefCounted

# 카트 밀기 혼자 써 보기 1: 적 없음.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o4e-shove",
	"rules": "octopus",
	"floor": "B3",
	"title": "밀고 가기",
	"tip": "막고 있으면 밀면 돼요.",
	"map": [
		"######",
		"###.E#",
		"###.##",
		"###..#",
		"#S.O.#",
		"######",
	],
	"guards": [],
	"requires": ["push"],
	"par": 6,
	"solution": "→→↑↑↑→",
}
