extends RefCounted

# 문어 버전: 연구원 둘을 처음 보는 방. 유인은 필요 없고, 두 시야가 비는 때를 기다렸다 지나간다.
# 생성기(seed=52 guards=2 w=6 h=7)로 뽑은 방. 연구원이 없으면 6수.
const DEF := {
	"id": "o3b-two",
	"rules": "octopus",
	"floor": "B2",
	"title": "두 명의 순찰",
	"tip": "둘 다 등을 돌릴 때 지나가요.",
	"map": [
		"######",
		"#....#",
		"#S...#",
		"#..~~#",
		"#....#",
		"#...E#",
		"######",
	],
	"guards": [
		{"path": [[2, 4], [2, 5]], "type": "aide"},
		{"path": [[3, 5], [3, 4]], "type": "aide"},
	],
	"requires": ["water", "enemy"],
	"par": 8,
	"solution": "↑→→→↓↓↓↓",
}
