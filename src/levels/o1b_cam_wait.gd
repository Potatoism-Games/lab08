extends RefCounted

# 문어 버전: 카메라 혼자 써 보기: 한 번 기다렸다 지나간다. 생성기(seed=71 cams=1 need=enemy w=6 h=6)로 뽑은 방.
const DEF := {
	"id": "o1b-cam-wait",
	"rules": "octopus",
	"floor": "B1",
	"title": "물가의 CCTV",
	"tip": "급할수록 한 번 쉬어 가요.",
	"map": [
		"######",
		"#S...#",
		"#....#",
		"#....#",
		"#~~.E#",
		"######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 3, "facing": 2},
	],
	"requires": ["water", "enemy"],
	"par": 7,
	"solution": "→↓↓↓·→→",
}
