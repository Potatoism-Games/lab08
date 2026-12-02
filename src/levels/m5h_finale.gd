extends RefCounted

# 어시장 챕터 끝 방: 상인 둘 + 좌판 주인 + 호스 + 얼음. 웅덩이 없음.
# 생성기(seed=3509 need=hose,ice,enemy guards=2 cams=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=3).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서 두세 칸을 오가게 고쳤다.
# 2026-12-02 플레이 테스트(적이 이번 턴 행동에 반응하지 않음): 같은 판에서 순찰로·좌판 방향을 바꿔 다시 맞췄다.
const DEF := {
	"id": "m5h-finale",
	"rules": "octopus",
	"theme": "market",
	"floor": "M5",
	"title": "마지막 하수구",
	"tip": "물줄기와 얼음을 모두 써야 닿아요.",
	"talk": ["저기 하수구! 바다 냄새가 나.", "상인 둘이 막고 있어…", "마지막이야. 바다로 간다!"],
	"map": [
		"#######",
		"#.....#",
		"##E#..#",
		"##.#..#",
		"#.....#",
		"#..I.S#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 1], [3, 1]], "look": "merchant"},
		{"type": "aide", "path": [[1, 5], [2, 5]], "look": "merchant"},
		{"type": "guard", "x": 1, "y": 4, "facing": 1, "look": "stall"},
	],
	"hoses": [
		{"x": 6, "y": 1, "dir": 3, "period": 2, "phase": 1},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 17,
	"solution": "←↑↑↑→↑↓←↓↓←↓·↑←↑↑",
}
