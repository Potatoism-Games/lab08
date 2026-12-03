extends RefCounted

# 자국 유인 혼자 써 보기 1: 한 칸 나가 찍고 돌아온다.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o2h-one-step",
	"rules": "octopus",
	"floor": "B2",
	"title": "한 발만",
	"tip": "한 발 찍고 물러나면, 보러 와요.",
	"map": [
		"######",
		"####.#",
		"###E~#",
		"#....#",
		"#S...#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [3, 3], [4, 3]]},
	],
	"requires": ["lure"],
	"par": 6,
	"solution": "↑↓→→↑↑",
}
