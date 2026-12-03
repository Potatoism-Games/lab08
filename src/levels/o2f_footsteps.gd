extends RefCounted

# 연구원 혼자 써 보기 2: 지나갈 때를 한 번 기다린다.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o2f-footsteps",
	"rules": "octopus",
	"floor": "B2",
	"title": "발소리 사이",
	"tip": "등을 돌릴 때까지 한 턴만.",
	"map": [
		"######",
		"#.E..#",
		"###.~#",
		"#....#",
		"###.S#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [3, 3], [3, 4]]},
	],
	"requires": ["enemy"],
	"par": 6,
	"solution": "↑↑↑·←←",
}
