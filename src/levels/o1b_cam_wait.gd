extends RefCounted

# 문어 버전: 카메라 혼자 써 보기: 한 번 기다렸다 지나간다. 카메라 규칙을 "돌아갈 쪽만"으로 바꾸며(2026-12-01) 생성기(seed=11 cams=1 need=water,enemy w=6 h=7)로 다시 뽑은 방.
const DEF := {
	"id": "o1b-cam-wait",
	"rules": "octopus",
	"floor": "B1",
	"title": "물가의 CCTV",
	"tip": "급할수록 한 번 쉬어 가요.",
	"map": [
		"######",
		"#.E..#",
		"#~...#",
		"#.##.#",
		"#.~#.#",
		"#.~.S#",
		"######",
	],
	"guards": [
		{"facing": 1, "type": "guard", "x": 4, "y": 2},
	],
	"requires": ["water", "enemy"],
	"par": 9,
	"solution": "←←↑←↑·↑↑→",
}
