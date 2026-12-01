extends RefCounted

# 문어 버전: 카트를 처음 배우는 방. 카트를 밀어 연구원 시야를 막아야 지나갈 수 있다.
# 생성기(seed=43 need=statue carts=1 w=6 h=6)로 뽑은 방.
const DEF := {
	"id": "o2b-cart-intro",
	"rules": "octopus",
	"floor": "B3",
	"title": "카트 한 대면 충분",
	"tip": "카트를 앞세우고 지나가요.",
	"map": [
		"######",
		"#S~..#",
		"#.O..#",
		"#....#",
		"#...E#",
		"######",
	],
	"guards": [
		{"path": [[3, 3], [3, 2]], "type": "aide"},
	],
	"requires": ["water", "statue"],
	"par": 10,
	"solution": "↓·→↑→→↓·↓↓",
}
