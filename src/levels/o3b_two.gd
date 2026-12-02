extends RefCounted

# 문어 버전: 연구원 둘을 처음 보는 방. 유인은 필요 없고, 두 시야가 비는 때를 기다렸다 지나간다.
# 생성기(seed=52 guards=2 w=6 h=7)로 뽑은 방. 연구원이 없으면 6수.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7014 need=water,enemy guards=2 w=6 h=7 parmin=7 parmax=10 maxwait=2)로 다시 뽑았다.
const DEF := {
	"id": "o3b-two",
	"rules": "octopus",
	"floor": "B2",
	"title": "2인 1조",
	"tip": "둘 다 등 돌리는 순간을 노려요.",
	"talk": ["둘이나?! 오늘 야근하는 날이야?"],
	"map": [
		"######",
		"#E...#",
		"#...~#",
		"#....#",
		"#...S#",
		"#....#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 1], [2, 1]]},
		{"type": "aide", "path": [[1, 4], [1, 5]]},
	],
	"requires": ["water", "enemy"],
	"par": 7,
	"solution": "↑↑←←·←↑",
}
