extends RefCounted

# 문어 버전 2구역(B2 화학 실험실): 순찰 연구원 앞에 먹물.
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7030 need=ink_bait,tube ink=1 guards=1 w=7 h=7 parmin=7 parmax=10 maxwait=1)로 다시 뽑았다.
const DEF := {
	"id": "o6e-ink-patrol",
	"rules": "octopus",
	"floor": "B4",
	"title": "먹물 냄새",
	"tip": "먹물 튄 쪽으로 연구원이 가요.",
	"map": [
		"#######",
		"#..E..#",
		"#.##..#",
		"#.#.~.#",
		"#.#.~.#",
		"#....S#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 1], [4, 1]]},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"par": 7,
	"solution": "↑↑T↑←↑↑←",
}
