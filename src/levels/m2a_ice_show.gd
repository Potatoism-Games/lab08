extends RefCounted

# 어시장 4: 얼음 보여 주기 (명세 15-2). 바닥만으로는 배수구까지 수분이 모자라 얼음에서 한 번 채운다.
# 생성기(seed=402 need=ice guards=0 ice=1 pools=1-1 w=7 h=8 noback=1 maxwait=1)로 뽑은 방.
const DEF := {
	"id": "m2a-ice-show",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "얼음 진열대",
	"tip": "얼음에 들어가면 수분이 차지만, 한 턴 꽁꽁.",
	"talk": ["으, 차가워! 얼음이잖아.", "물기는 채워지는데… 몸이 굳어서 못 움직이겠어."],
	"teach": "ice",
	"map": [
		"#######",
		"#.###~#",
		"#E###.#",
		"#.###.#",
		"#.....#",
		"#...I.#",
		"#....S#",
		"#######",
	],
	"guards": [
	],
	"requires": ["ice"],
	"tutorial": true,
	"par": 9,
	"guide": "↑←·↑←←←↑↑",
	"solution": "↑←·↑←←←↑↑",
}
