extends RefCounted

# 문어 버전: 카트를 처음 배우는 방. 카트를 밀어 연구원 시야를 막아야 지나갈 수 있다.
# 생성기(seed=43 need=statue carts=1 w=6 h=6)로 뽑은 방.
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6043 need=statue,push carts=1 guards=1 w=6 h=6 parmin=8 parmax=12 maxwait=2)로 다시 뽑았다.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7222 need=statue,push carts=1 guards=2 w=7 h=6 parmin=8 parmax=13 maxwait=2)로 다시 뽑았다.
const DEF := {
	"id": "o2b-cart-intro",
	"rules": "octopus",
	"floor": "B3",
	"title": "카트 한 대면 충분",
	"tip": "카트를 앞세우고 지나가요.",
	"map": [
		"#######",
		"#E...~#",
		"#...#.#",
		"#.O...#",
		"#...~S#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 4], [1, 3], [1, 2]]},
		{"type": "aide", "path": [[2, 1], [3, 1], [4, 1]]},
	],
	"requires": ["water", "statue"],
	"par": 8,
	"solution": "←·↑←←↑←↑",
}
