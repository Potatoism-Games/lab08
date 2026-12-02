extends RefCounted

# 어시장 M5: 상인 + 좌판 주인 둘 + 호스 + 얼음.
# 생성기(seed=4501 need=hose,ice,enemy guards=1 cams=2 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
# 2026-12-02: 제자리에 서 있던 상인을 좌판 주인(매 턴 도는 카메라)으로 바꿨다. 풀이·par 그대로.
const DEF := {
	"id": "m5f-dock-hall",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "생선 저울",
	"tip": "얼음에서 기다리며 시야를 읽어요.",
	"talk": ["저울 위에 올라가면 안 돼…"],
	"map": [
		"#######",
		"#...S.#",
		"#...#I#",
		"#.#.#.#",
		"#...#.#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 3, "y": 4, "facing": 0, "look": "stall"},
		{"type": "guard", "x": 2, "y": 4, "facing": 0, "look": "stall"},
		{"type": "guard", "x": 1, "y": 3, "facing": 0, "look": "stall"},
	],
	"hoses": [
		{"x": 2, "y": 3, "dir": 2, "period": 3, "phase": 0},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 14,
	"solution": "→↓·↓·↑·↓↓↓←←←←",
}
