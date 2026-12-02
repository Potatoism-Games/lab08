extends RefCounted

# 어시장 M5: 상인 둘 + 호스 + 얼음 + 기다리기.
# 생성기(seed=5503 need=hose,ice,wait guards=2 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서, 두 칸 이상 순찰하는 방으로 다시 뽑았다.
const DEF := {
	"id": "m5b-dock-pair",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "두 상인",
	"tip": "둘이 엇갈릴 때를 기다려요.",
	"map": [
		"#######",
		"#I#..E#",
		"#.....#",
		"#S....#",
		"#.##..#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 2], [4, 2], [3, 2]], "look": "merchant"},
		{"type": "aide", "path": [[2, 5], [1, 5]], "look": "merchant"},
	],
	"hoses": [
		{"x": 4, "y": 0, "dir": 2, "period": 2, "phase": 0},
	],
	"requires": ["hose", "ice", "wait", "lure"],
	"par": 14,
	"solution": "→·↑←↑·↓↓→→→↑↑→",
}
