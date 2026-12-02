extends RefCounted

# 어시장 M2: 얼음 + 먹물.
# 생성기(seed=1205 need=ice,tube ink=1 guards=1 ice=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6205 need=ice,tube ink=1 guards=1 ice=1 pools=0-1 w=7 h=7 parmin=9 parmax=11 maxwait=2 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m2i-ice-ink",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "얼음과 먹물",
	"tip": "얼음으로 채우고 먹물로 길을 열어요.",
	"map": [
		"#######",
		"#S....#",
		"#..#..#",
		"#..#..#",
		"#.....#",
		"#I...E#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [2, 4]], "look": "merchant"},
	],
	"tubes": 1,
	"requires": ["ice", "tube"],
	"par": 10,
	"solution": "↓↓↓↓·T↑→→→→",
}
