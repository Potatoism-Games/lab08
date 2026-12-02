extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 먹물 복습. 순찰 연구원에게 먹물을 쏘고, 돌아가는 카메라를 피해 나간다.
# 생성기(tools/gen_octo_rooms.gd seed=13 need=tube,water guards=1 cams=1 ink=1 w=7 h=7 parmin=9 parmax=13)로 뽑은 방.
const DEF := {
	"id": "o6f-ink-review",
	"rules": "octopus",
	"floor": "B4",
	"title": "시약 선반",
	"tip": "먹물로 꾀고, 카메라는 피해서.",
	"talk": ["연구원: 08번이 이 층에 있대! 찾아!"],
	"map": [
		"#######",
		"#.....#",
		"#E...~#",
		"#..#..#",
		"#....S#",
		"#.#####",
		"#######",
	],
	"guards": [
		{"path": [[3, 2], [3, 1]], "type": "aide"},
		{"facing": 3, "type": "guard", "x": 2, "y": 3},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"par": 9,
	"solution": "↑↑↑T←↓←←←←",
}
