extends RefCounted

# 어시장 M3: 호스 + 상자 밀기. 상자를 밀면 물줄기도 막힌다.
# 생성기(seed=1303 need=hose,statue,push carts=1 hoses=1 guards=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6303 need=hose,statue,push carts=1 hoses=1 guards=1 pools=0-1 w=7 h=7 parmin=10 parmax=13 maxwait=2 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m3f-hose-box",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "상자 물막이",
	"tip": "상자를 밀어 길을 내요.",
	"map": [
		"#######",
		"#S....#",
		"#.#...#",
		"#....E#",
		"#.#O#~#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 3], [3, 2], [3, 1]], "look": "merchant"},
	],
	"hoses": [
		{"x": 6, "y": 3, "dir": 3, "period": 3, "phase": 1},
	],
	"requires": ["hose", "statue"],
	"par": 13,
	"solution": "↓↓→·←↓↓→→↑↑→→",
}
