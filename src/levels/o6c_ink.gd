extends RefCounted

# 문어 버전 B4: 먹물 미끼 혼자 써 보기. 길목의 연구원이 먹물 자국을 보고 따라가 길이 열린다 (먹물 자국이 없으면 못 품).
# 생성기(tools/gen_octo_rooms.gd)로 뽑고 풀이가 깔끔한 것을 골랐다.
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6044 need=ink_bait,tube ink=1 guards=1 w=6 h=6 parmin=6 parmax=10 maxwait=1)로 다시 뽑았다.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7029 need=ink_bait,tube ink=1 guards=1 w=6 h=6 parmin=6 parmax=9 maxwait=1)로 다시 뽑았다.
const DEF := {
	"id": "o6c-ink",
	"rules": "octopus",
	"floor": "B4",
	"title": "길목 지킴이",
	"tip": "먹물로 저쪽으로 보내 버려요.",
	"map": [
		"######",
		"#.~.S#",
		"#....#",
		"#....#",
		"#E...#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 1], [3, 2], [3, 3]]},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_bait"],
	"par": 7,
	"solution": "T↓←←↓↓↓←",
}
