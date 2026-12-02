extends RefCounted

# 어시장 M4: 얼음 + 호스 + 상인.
# 생성기(seed=1406 need=hose,ice,wait guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
const DEF := {
	"id": "m4e-ice-cave",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "얼음 굴",
	"tip": "얼음에서 풀리면 바로 물줄기로.",
	"map": [
		"#######",
		"#.....#",
		"#I##..#",
		"#S##..#",
		"#.##.##",
		"#....E#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 4]], "facing": 2, "look": "merchant"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 2, "phase": 0},
	],
	"requires": ["hose", "ice", "wait"],
	"par": 13,
	"solution": "↑·↑→→→→↓↓←↓↓→",
}
