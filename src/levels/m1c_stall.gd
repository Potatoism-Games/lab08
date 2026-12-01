extends RefCounted

# 어시장 3: 복습: 좌판 주인(카메라 규칙) + 스티로폼 상자 밀기.
# 생성기(seed=393 need=push cams=1 carts=1 guards=0 w=7 h=7 noback=1 maxwait=2)로 뽑은 방.
const DEF := {
	"id": "m1c-stall",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "좌판 사이",
	"tip": "상자를 밀어 길을 내요.",
	"talk": ["좌판 아줌마가 두리번두리번…", "스티로폼 상자, 밀면 밀리겠지?"],
	"map": [
		"#######",
		"#.#..S#",
		"#.#.#.#",
		"#.#~.O#",
		"#.E...#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 2, "facing": 1, "look": "stall"},
	],
	"requires": ["water", "push", "enemy"],
	"par": 8,
	"solution": "↓↓↓←↑←↓←",
}
