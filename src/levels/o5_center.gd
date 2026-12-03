extends RefCounted

# 문어 버전 1구역 마지막 방: 지금까지 배운 것 섞기 (수분, 유인, 카트, 연구원 둘).
# 물자국과 카트 둘 다 없으면 못 푼다. 생성기(seed=21 need=lure,statue guards=2 carts=1)로 뽑은 방.
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6021 need=lure,statue,push guards=2 carts=1 w=7 h=8 parmin=15 parmax=22 maxwait=3)로 다시 뽑았다.
const DEF := {
	"id": "o5-center",
	"rules": "octopus",
	"floor": "B4",
	"title": "중앙 수조실",
	"tip": "배운 걸 다 써요.",
	"needStars": 150,
	"map": [
		"#######",
		"#.....#",
		"##.~#.#",
		"#SO...#",
		"#~..~.#",
		"#####.#",
		"#####E#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 3], [3, 3]]},
		{"type": "aide", "path": [[3, 4], [3, 3]]},
	],
	"requires": ["water", "lure", "statue"],
	"par": 16,
	"solution": "→·←↓·→↑·←↓→→→→↓↓",
}
