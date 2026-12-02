extends RefCounted

# 어시장 M5: 상인 둘 + 호스 + 얼음.
# 생성기(seed=4601 need=hose,ice,enemy guards=2 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서 두세 칸을 오가게 고쳤다.
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6601 need=hose,ice,enemy guards=2 hoses=1 ice=1 pools=0-0 w=7 h=7 parmin=12 parmax=15 maxwait=2 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m5e-dock-twins",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "갈림 통로",
	"tip": "두 상인 사이로 빠져나가요.",
	"map": [
		"#######",
		"#E#...#",
		"#.#...#",
		"#....S#",
		"#.I...#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 2], [4, 3], [4, 4]], "look": "merchant"},
		{"type": "aide", "path": [[3, 4], [4, 4], [5, 4]], "look": "merchant"},
	],
	"hoses": [
		{"x": 4, "y": 0, "dir": 2, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 14,
	"solution": "↑↑←←↓↓←·↓·↑←↑↑",
}
