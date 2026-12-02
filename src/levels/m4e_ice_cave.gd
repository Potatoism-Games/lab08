extends RefCounted

# 어시장 M4: 얼음 + 호스 + 상인.
# 생성기(seed=5407 need=hose,ice,wait guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서, 두 칸 이상 순찰하는 방으로 다시 뽑았다.
const DEF := {
	"id": "m4e-ice-cave",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "얼음 굴",
	"tip": "얼음에서 풀리면 바로 물줄기로.",
	"map": [
		"#######",
		"#.I...#",
		"#S###.#",
		"#.##..#",
		"#.##..#",
		"###.E.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 4], [4, 3]], "look": "merchant"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "wait"],
	"par": 11,
	"solution": "↑→·→→→↓↓↓↓←",
}
