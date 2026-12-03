extends RefCounted

# 감전 보여 주기. 예전 첫 방 o7d(13수)가 길어서 앞에 넣었다.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o7h-zap-show",
	"rules": "octopus",
	"floor": "B5",
	"title": "찌릿한 물",
	"tip": "집게가 물을 치면, 이어진 물이 전부 찌릿.",
	"talk": ["바닥이 다 물이야… 왠지 불안해.", "집게가 물을 치면… 찌릿하겠지?"],
	"teach": "shock",
	"map": [
		"######",
		"#....#",
		"#~.T.#",
		"#~.~E#",
		"#S.~.#",
		"######",
	],
	"guards": [],
	"boss": {"hp": 1, "x": 2, "y": 4},
	"requires": ["lure", "shock"],
	"tutorial": true,
	"par": 8,
	"guide": "↑→↑·↓→↑→",
	"solution": "↑→↑·↓→↑→",
}
