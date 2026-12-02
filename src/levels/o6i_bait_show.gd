extends RefCounted

# 문어 버전: 먹물 미끼 보여 주기: 먹물을 연구원 옆에 던지면 자국을 보고 따라간다. 생성기(seed=6 need=ink_bait)로 뽑은 방.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7028 need=ink_bait,tube ink=1 guards=1 w=6 h=6 parmin=6 parmax=8 maxwait=1)로 다시 뽑았다.
const DEF := {
	"id": "o6i-bait-show",
	"rules": "octopus",
	"floor": "B4",
	"title": "먹물 미끼",
	"tip": "먹물 자국도 연구원이 따라와요.",
	"talk": ["먹물 냄새로도 낚이려나?"],
	"teach": "ink_bait",
	"map": [
		"######",
		"#E~..#",
		"#....#",
		"#....#",
		"#...S#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [2, 2], [1, 2]]},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"tutorial": true,
	"par": 7,
	"guide": "↑←T↑←↑↑←",
	"solution": "↑←T↑←↑↑←",
}
