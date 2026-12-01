extends RefCounted

# 문어 버전 두 번째 방: 물 칸에 한 번 들르기. 배수구까지 8칸이라 물 없이는 말라 버린다.
const DEF := {
	"id": "o0b-water",
	"rules": "octopus",
	"floor": "B1",
	"title": "마르기 전에",
	"tip": "움직일수록 몸이 말라요. 웅덩이에 첨벙!",
	"talk": ["으, 벌써 몸이 땅긴다…", "물, 물! 저 웅덩이까지만!"],
	"teach": "water",
	"map": [
		"#########",
		"#S...~..#",
		"#######.#",
		"#######E#",
		"#########",
	],
	"guards": [],
	"requires": ["water"],
	"tutorial": true,
	"par": 8,
	"guide": "→→→→→→↓↓",
	"solution": "→→→→→→↓↓",
}
