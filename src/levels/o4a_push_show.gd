extends RefCounted

# 문어 버전: 카트 밀기 보여 주기: 길 가운데 카트를 밀고 지나간다.
const DEF := {
	"id": "o4a-push-show",
	"rules": "octopus",
	"floor": "B3",
	"title": "카트 밀기",
	"tip": "카트에 부딪히면 밀려요.",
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
