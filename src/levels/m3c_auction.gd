extends RefCounted

# 어시장 10: 챕터 끝 경매장. 좌판 주인 셋이 두리번거리고, 물은 얼음과 호스뿐.
# 생성기(seed=462 need=hose,ice cams=3 guards=0 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2)로 뽑은 방.
const DEF := {
	"id": "m3c-auction",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "경매장",
	"tip": "물줄기가 오는 턴을 세어 두세요.",
	"talk": ["딸랑딸랑, 경매 시작이다.", "좌판 주인들이 사방을 봐… 누가 날 사 가기 전에!", "저 하수구만 지나면 바다야. 제발!"],
	"map": [
		"#######",
		"####.E#",
		"####..#",
		"#.....#",
		"#I.#..#",
		"#S....#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 2, "y": 3, "facing": 1, "look": "stall"},
		{"type": "guard", "x": 4, "y": 1, "facing": 2, "look": "stall"},
		{"type": "guard", "x": 3, "y": 3, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 6, "y": 4, "dir": 3, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 12,
	"solution": "↑·→↓→→↑→·↑↑↑",
}
