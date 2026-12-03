extends RefCounted

# 문어 버전: 카트 혼자 써 보기. 연구원이 선반 사이를 두 칸씩 오간다. 카트를 그 줄로 밀어 넣어야 시야가 가려진다.
# 2026-12-02 교체: 예전 방은 카트가 처음부터 시야를 막고 있어서 밀지 않고도 풀렸다.
# 생성기(seed=203 need=statue,push guards=1 carts=1 w=6 h=6 noback=1)로 뽑은 방.
const DEF := {
	"id": "o4d-cart-shelf",
	"rules": "octopus",
	"floor": "B4",
	"title": "선반 사이",
	"tip": "카트를 밀어 넣어 눈을 가려요.",
	"map": [
		"######",
		"#.~~E#",
		"#....#",
		"#.O..#",
		"#S...#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [4, 2]]},
	],
	"requires": ["water", "statue"],
	"par": 8,
	"solution": "→↑←↑↑→→→",
}
