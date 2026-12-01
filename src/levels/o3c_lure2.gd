extends RefCounted

# 문어 버전: 두 번째 유인 방. 연구원 한 명이 출구 앞 통로를 순찰한다.
# 생성기(seed=51 need=lure w=7 h=7)로 뽑은 방. 물자국이 없으면 못 푼다.
const DEF := {
	"id": "o3c-lure2",
	"rules": "octopus",
	"floor": "B2",
	"title": "물기 많은 날",
	"tip": "막 물에서 나온 발자국은 오래 가요.",
	"talk": ["물에서 막 나오니까 자국이 진하네.", "진할수록 오래 남는구나…"],
	"teach": "trail_strength",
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
		{"path": [[3, 4], [2, 4], [1, 4]], "type": "aide"},
	],
	"requires": ["water", "lure", "wet_timing"],
	"tutorial": true,
	"par": 12,
	"solution": "→↓↓·↓↑←←←↓↓←",
}
