extends RefCounted

# 어시장 M5: 상인 둘 + 호스 + 얼음 + 기다리기.
# 생성기(seed=5503 need=hose,ice,wait guards=2 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서, 두 칸 이상 순찰하는 방으로 다시 뽑았다.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7072 need=hose,ice,wait guards=2 hoses=1 ice=1 pools=0-0 w=7 h=7 parmin=12 parmax=16 maxwait=3 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m5b-dock-pair",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "두 상인",
	"tip": "둘이 엇갈릴 때를 기다려요.",
	"map": [
		"#######",
		"#.##.S#",
		"#.###.#",
		"#....I#",
		"#E....#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 3], [4, 4]], "look": "merchant"},
		{"type": "aide", "path": [[2, 5], [2, 4]], "look": "merchant"},
	],
	"hoses": [
		{"x": 4, "y": 6, "dir": 0, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "wait"],
	"par": 13,
	"solution": "↓↓·↓·↓←←↑↑←←↓",
}
