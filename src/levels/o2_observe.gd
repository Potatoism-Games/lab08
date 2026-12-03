extends RefCounted

# 문어 버전 1구역 두 번째 방: 연구원이 물자국을 따라온다는 걸 가르친다.
# 물자국이 하나도 안 남으면 못 푼다 (requires "lure"). 무작위 생성 + 솔버로 고른 뒤 다듬은 방.
const DEF := {
	"id": "o2-observe",
	"rules": "octopus",
	"floor": "B3",
	"title": "관찰실",
	"tip": "젖은 발자국을 보면 연구원이 따라와요.",
	"talk": ["어, 내 발자국… 저 사람이 보고 있어.", "그럼 저쪽으로 흘려 볼까?"],
	"teach": "trail_lure",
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
		{"path": [[3, 2], [4, 2], [5, 2]], "type": "aide"},
	],
	"requires": ["water", "lure"],
	"tutorial": true,
	"par": 10,
	"guide": "←↑→→→→↓↓↓↓",
	"solution": "←↑→→→→↓↓↓↓",
}
