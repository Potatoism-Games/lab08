extends RefCounted

# 어시장 M2: 얼음 + 상자 밀기.
# 생성기(seed=5203 need=ice,statue,push carts=1 ice=1 guards=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서, 두 칸 이상 순찰하는 방으로 다시 뽑았다.
const DEF := {
	"id": "m2g-ice-box",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "얼음 상자",
	"tip": "상자를 밀어 상인 눈을 막아요.",
	"talk": ["스티로폼 상자… 생선 냄새 나."],
	"map": [
		"#######",
		"#..I.S#",
		"#..O..#",
		"#.....#",
		"#.....#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [3, 3]], "look": "merchant"},
	],
	"requires": ["ice", "statue"],
	"par": 10,
	"solution": "←←··↓←←↓↓↓",
}
