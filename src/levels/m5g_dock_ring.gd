extends RefCounted

# 어시장 M5: 좌판 주인 셋이 모여 있고 상인이 지킨다. 호스 + 얼음.
# 생성기(seed=4604 need=hose,ice,enemy cams=3 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 제자리에 서 있던 상인을 좌판 주인(매 턴 도는 카메라)으로 바꿨다. 풀이·par 그대로.
const DEF := {
	"id": "m5g-dock-ring",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "좌판 넷",
	"tip": "넷이 다른 데를 볼 때 지나가요.",
	"map": [
		"#######",
		"#S....#",
		"##...I#",
		"##....#",
		"#.....#",
		"#...E.#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 5, "y": 3, "facing": 0, "look": "stall"},
		{"type": "guard", "x": 4, "y": 4, "facing": 3, "look": "stall"},
		{"type": "guard", "x": 5, "y": 4, "facing": 1, "look": "stall"},
		{"type": "guard", "x": 3, "y": 4, "facing": 2, "look": "stall"},
	],
	"hoses": [
		{"x": 6, "y": 5, "dir": 3, "period": 4, "phase": 3},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 14,
	"solution": "→↓→→→·←↓←←↓↓→→",
}
