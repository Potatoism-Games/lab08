extends RefCounted

# 어시장 M4: 호스 + 얼음 + 기다리기.
# 생성기(seed=5406 need=hose,ice,wait guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서, 두 칸 이상 순찰하는 방으로 다시 뽑았다.
const DEF := {
	"id": "m4b-cold-wait",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "냉동 선반",
	"tip": "물줄기가 올 때까지 한 턴 기다려요.",
	"map": [
		"#######",
		"#E....#",
		"#.....#",
		"#I###.#",
		"#.###S#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 2], [4, 1]], "look": "merchant"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 3, "phase": 0},
	],
	"requires": ["hose", "ice", "wait"],
	"par": 10,
	"solution": "↓←←←←↑↑·↑↑",
}
