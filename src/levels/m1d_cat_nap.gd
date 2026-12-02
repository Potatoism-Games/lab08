extends RefCounted

# 어시장 M1: 고양이 + 웅덩이에서 기다리기.
# 생성기(seed=1101 need=wait,enemy guards=1 look=cat pools=1-2 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6101 need=wait,enemy guards=1 look=cat pools=1-2 w=7 h=7 parmin=8 parmax=11 maxwait=2 market=1)로 다시 뽑았다.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7040 need=wait,enemy guards=1 look=cat pools=1-2 w=7 h=7 parmin=8 parmax=10 maxwait=2 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m1d-cat-nap",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "웅덩이 낮잠",
	"tip": "물 위에선 기다려도 안 말라요.",
	"talk": ["고양이가 왔다 갔다…", "웅덩이에서 숨죽이고 기다리자."],
	"map": [
		"#######",
		"#..~.##",
		"#S#.###",
		"#...###",
		"##....#",
		"#...E##",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [1, 3]], "look": "cat"},
	],
	"requires": ["water", "wait", "enemy"],
	"par": 9,
	"solution": "↑→→↓·↓↓→↓",
}
