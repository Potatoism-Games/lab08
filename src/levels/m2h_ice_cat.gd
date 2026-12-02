extends RefCounted

# 어시장 M2: 얼음 + 고양이.
# 생성기(seed=3204 need=ice,enemy guards=1 look=cat ice=1 pools=1-2 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서 두세 칸을 오가게 고쳤다.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7049 need=ice,enemy guards=1 look=cat ice=1 pools=1-2 w=7 h=7 parmin=8 parmax=10 maxwait=2 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m2h-ice-cat",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "고양이와 얼음",
	"tip": "고양이가 등을 돌렸을 때 얼어요.",
	"talk": ["창고에도 고양이가?!"],
	"map": [
		"#######",
		"#E....#",
		"#...#.#",
		"#..##S#",
		"#.I..~#",
		"#..####",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 1], [3, 1], [2, 1]], "look": "cat"},
	],
	"requires": ["ice", "enemy"],
	"par": 9,
	"solution": "↓←←←·↑↑←↑",
}
