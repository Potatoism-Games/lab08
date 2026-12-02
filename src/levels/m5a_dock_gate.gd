extends RefCounted

# 어시장 M5 첫 방: 위판장. 호스 + 얼음 + 먹물 미끼.
# 생성기(seed=3506 need=hose,ink_bait,tube ink=1 guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서 두세 칸을 오가게 고쳤다.
const DEF := {
	"id": "m5a-dock-gate",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "위판장 입구",
	"tip": "먹물 자국으로 상인을 붙잡아요.",
	"talk": ["위판장이다. 생선이 산더미야.", "여기만 지나면 부둣가야!"],
	"map": [
		"#######",
		"#EI...#",
		"#.....#",
		"###...#",
		"###.###",
		"###.S##",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [4, 2], [5, 2]], "look": "merchant"},
	],
	"hoses": [
		{"x": 5, "y": 0, "dir": 2, "period": 3, "phase": 2},
	],
	"tubes": 1,
	"requires": ["hose", "tube", "ink_bait"],
	"par": 12,
	"solution": "←↑T↑↑→→↑←←←←↑",
}
