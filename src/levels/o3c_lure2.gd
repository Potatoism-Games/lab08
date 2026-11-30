extends RefCounted

# 문어 버전: 두 번째 유인 방. 연구원 한 명이 출구 앞 통로를 순찰한다.
# 생성기(seed=51 need=lure w=7 h=7)로 뽑은 방. 물자국이 없으면 못 푼다.
const DEF := {
	"id": "o3c-lure2",
	"rules": "octopus",
	"floor": "B1",
	"title": "두 번째 미끼",
	"tip": "자국으로 연구원을 출구에서 떼어 내요.",
	"map": [
		"#######",
		"##..S.#",
		"##.#..#",
		"##..~~#",
		"#...~.#",
		"#E..###",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 4], [2, 4], [1, 4]]},
	],
	"requires": ["water", "lure"],
	"par": 12,
	"solution": "→↓↓·↓↑←←←↓↓←",
}
