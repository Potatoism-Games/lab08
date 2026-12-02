extends RefCounted

# 문어 버전: 물에서 기다리기 혼자 써 보기: 대기 없이는 못 푼다. 생성기(seed=94 need=wait w=6 h=6)로 뽑은 방.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7013 need=wait,water guards=1 w=6 h=6 parmin=6 parmax=9 maxwait=2)로 다시 뽑았다.
const DEF := {
	"id": "o2c-wait-pool",
	"rules": "octopus",
	"floor": "B2",
	"title": "숨죽이기",
	"tip": "웅덩이에 몸 담그고, 지나갈 때까지.",
	"map": [
		"######",
		"#...E#",
		"#~..~#",
		"#.~..#",
		"#S...#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [2, 2]]},
	],
	"requires": ["water", "wait"],
	"par": 7,
	"solution": "↑→→→·↑↑",
}
