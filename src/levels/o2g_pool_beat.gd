extends RefCounted

# 물에서 기다리기 혼자 써 보기: 웅덩이에서 한 턴만 기다린다.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o2g-pool-beat",
	"rules": "octopus",
	"floor": "B2",
	"title": "물속 한 박자",
	"tip": "웅덩이 안에서 한 턴, 그다음 출발.",
	"map": [
		"######",
		"#..#.#",
		"#S.~.#",
		"#..~.#",
		"#...E#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [1, 3]]},
	],
	"requires": ["water", "wait", "enemy"],
	"par": 6,
	"solution": "→→·↓↓→",
}
