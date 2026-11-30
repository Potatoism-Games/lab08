extends RefCounted

# 문어 버전 1구역 두 번째 방: 연구원이 물자국을 따라온다는 걸 가르친다.
# 물자국이 하나도 안 남으면 못 푼다 (requires "lure"). 무작위 생성 + 솔버로 고른 뒤 다듬은 방.
const DEF := {
	"id": "o2-observe",
	"rules": "octopus",
	"floor": "B1",
	"title": "관찰실",
	"tip": "연구원은 젖은 자국을 따라가요.",
	"map": [
		"#######",
		"#~...~#",
		"#.S...#",
		"#####.#",
		"#####.#",
		"#####E#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [4, 2], [5, 2]]},
	],
	"requires": ["water", "lure"],
	"par": 10,
	"solution": "←↑→→→→↓↓↓↓",
}
