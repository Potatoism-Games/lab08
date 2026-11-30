extends RefCounted

# 문어 버전 두 번째 방: 물 칸에 한 번 들르기. 배수구까지 8칸이라 물 없이는 말라 버린다.
const DEF := {
	"id": "o0b-water",
	"rules": "octopus",
	"floor": "B1",
	"title": "마르기 전에",
	"tip": "움직일 때마다 수분이 1씩 줄어요(위쪽 물방울). 0이 되면 말라 버려요. 가는 길의 물웅덩이에 들르면 다시 가득 차요.",
	"map": [
		"#########",
		"#S...~..#",
		"#######.#",
		"#######E#",
		"#########",
	],
	"guards": [],
	"requires": ["water"],
	"par": 8,
	"tutorial": true,
	"solution": "→→→→→→↓↓",
}
