extends RefCounted

# 문어 버전 1구역 세 번째 방: 실험 카트로 연구원의 시야를 가린다.
# 카트를 빼면 못 푼다 (requires "statue"). 생성기(seed=5 need=statue carts=1)로 뽑은 방.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7124 need=statue,push carts=1 guards=1 cams=1 w=7 h=7 parmin=11 parmax=16 maxwait=2)로 다시 뽑았다.
const DEF := {
	"id": "o3-cart",
	"rules": "octopus",
	"floor": "B3",
	"title": "장비 보관실",
	"tip": "카트 뒤로 살금살금.",
	"talk": ["카트 위에 저거… 소스 통이야?!"],
	"map": [
		"#######",
		"#...S~#",
		"#.....#",
		"#.....#",
		"#E.O.~#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 5], [2, 4], [2, 3]]},
		{"type": "guard", "x": 4, "y": 2, "facing": 3},
	],
	"requires": ["water", "statue"],
	"par": 11,
	"solution": "→·↓↓↓←←↓←←↑",
}
