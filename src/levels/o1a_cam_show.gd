extends RefCounted

# 문어 버전: 감시 카메라 보여 주기: 그냥 지나가면 되지만 카메라가 도는 게 보인다.
const DEF := {
	"id": "o1a-cam-show",
	"rules": "octopus",
	"floor": "B1",
	"title": "회전 카메라",
	"tip": "노란 칸은 카메라가 돌아서 볼 곳. 거기서 멈추면 찍혀요.",
	"talk": ["저 눈알 같은 거, 빙글빙글 도네?", "노란 데만 안 밟으면 되겠지…?"],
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
