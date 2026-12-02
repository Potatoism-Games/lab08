extends RefCounted

# 어시장 1: 챕터 첫 방. 복습: 물웅덩이 + 상인 순찰 (연구원 규칙 그대로, 생김새만 상인).
# 생성기(seed=371 need=water,enemy guards=1 pools=1-3 w=7 h=7 noback=1 maxwait=1)로 뽑은 방.
# 2026-12-02 플레이 테스트: 적이 이번 턴 행동에 반응하지 않고 부딪힘도 움직인 뒤 판정하게 바뀌어(명세 5·9절)
# 생성기(seed=7037 need=water,enemy guards=1 pools=1-3 w=7 h=7 parmin=8 parmax=10 maxwait=1 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m1a-alley",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "활어 골목",
	"tip": "상인이 등을 돌린 틈에 지나가요.",
	"talk": ["바다다! …가 아니라 그물이잖아.", "여긴 또 어디야. 비린내 진동하네…", "상인 아저씨 지나가면 하수구로."],
	"map": [
		"#######",
		"#...###",
		"#....~#",
		"#S#...#",
		"#.###.#",
		"#....E#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 5], [4, 5]], "look": "merchant"},
	],
	"requires": ["water", "enemy"],
	"par": 8,
	"solution": "↑→→→→↓↓↓",
}
