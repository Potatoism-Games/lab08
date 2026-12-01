extends RefCounted

# 문어 버전: 카트 밀기 보여 주기: 길 가운데 카트를 밀고 지나간다.
const DEF := {
	"id": "o4a-push-show",
	"rules": "octopus",
	"floor": "B3",
	"title": "실험 카트",
	"tip": "부딪히면 밀려요.",
	"talk": ["여긴 장비실인가 봐. 기름 냄새…", "이 카트, 밀면 굴러가겠는데?"],
	"teach": "cart_push",
	"map": [
		"######",
		"#S.O.#",
		"###.##",
		"###E##",
		"######",
	],
	"guards": [],
	"tutorial": true,
	"par": 4,
	"guide": "→→↓↓",
	"solution": "→→↓↓",
}
