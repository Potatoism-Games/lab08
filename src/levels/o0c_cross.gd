extends RefCounted

# 문어 버전: 물에서 기다리기 보여 주기. 순찰 연구원이 길을 가로지른다.
# 물웅덩이에서 기다리면 수분이 줄지 않으니, 연구원이 등을 돌릴 때까지 기다렸다 건넌다.
const DEF := {
	"id": "o0c-cross",
	"rules": "octopus",
	"floor": "B2",
	"title": "순찰 통로",
	"tip": "물 위에서 기다리면 안 말라요.",
	"hint": "tap",
	"teach": "wait_water",
	"map": [
		"#########",
		"#S~....E#",
		"###.#####",
		"###.#####",
		"###.#####",
		"###.#####",
		"#########",
	],
	"guards": [
		{"path": [[3, 5], [3, 4], [3, 3], [3, 2]], "type": "aide"},
	],
	"requires": ["enemy"],
	"tutorial": true,
	"par": 8,
	"guide": "→··→→→→→",
	"solution": "→··→→→→→",
}
