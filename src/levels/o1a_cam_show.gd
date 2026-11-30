extends RefCounted

# 문어 버전: 감시 카메라 보여 주기: 그냥 지나가면 되지만 카메라가 도는 게 보인다.
const DEF := {
	"id": "o1a-cam-show",
	"rules": "octopus",
	"floor": "B1",
	"title": "돌아가는 눈",
	"tip": "노란 칸은 카메라 눈이에요. 매 턴 돌아요.",
	"teach": "camera",
	"map": [
		"#######",
		"#S...E#",
		"###.###",
		"###.###",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 3, "facing": 1},
	],
	"tutorial": true,
	"par": 4,
	"guide": "→→→→",
	"solution": "→→→→",
}
