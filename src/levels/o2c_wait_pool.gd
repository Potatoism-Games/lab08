extends RefCounted

# 문어 버전: 물에서 기다리기 혼자 써 보기: 대기 없이는 못 푼다. 생성기(seed=94 need=wait w=6 h=6)로 뽑은 방.
const DEF := {
	"id": "o2c-wait-pool",
	"rules": "octopus",
	"floor": "B2",
	"title": "숨죽이기",
	"tip": "웅덩이에 몸 담그고, 지나갈 때까지.",
	"map": [
		"######",
		"#E...#",
		"#....#",
		"#..~~#",
		"#.~.S#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 2], [2, 2], [3, 2]]},
	],
	"requires": ["water", "wait"],
	"par": 7,
	"solution": "↑·↑↑←←←",
}
