extends RefCounted

# 문어 버전: 카트를 처음 배우는 방. 카트를 밀어 연구원 시야를 막아야 지나갈 수 있다.
# 생성기(seed=43 need=statue carts=1 w=6 h=6)로 뽑은 방.
const DEF := {
	"id": "o2b-cart-intro",
	"rules": "octopus",
	"floor": "B1",
	"title": "카트 한 대",
	"tip": "실험 카트는 밀 수 있어요. 카트는 연구원의 시야를 막아요. 카트를 연구원 앞으로 밀어 넣고 그 뒤로 지나가 보세요.",
	"map": [
		"######",
		"#S~..#",
		"#.O..#",
		"#....#",
		"#...E#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 3], [3, 2]]},
	],
	"requires": ["water", "statue"],
	"par": 9,
	"solution": "↓·→↑→→↓↓↓",
}
