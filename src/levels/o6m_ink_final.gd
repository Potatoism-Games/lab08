extends RefCounted

# 먹물 구역의 끝 방: 먹물 + 물자국 유인을 함께 써야 풀린다.
# 2026-12-04 레벨 검토 반영. 생성기로 뽑은 방.
const DEF := {
	"id": "o6m-ink-final",
	"rules": "octopus",
	"floor": "B5",
	"title": "실험실 출구",
	"tip": "먹물은 한 발뿐. 발자국도 써요.",
	"talk": ["먹물은 이제 한 번 남았어…", "여기만 나가면 실험실 끝이야!"],
	"map": [
		"#######",
		"#.S..##",
		"#...~##",
		"####..#",
		"#....E#",
		"#.....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 3], [5, 3]]},
		{"type": "aide", "path": [[1, 5], [2, 5]]},
	],
	"tubes": 1,
	"requires": ["water", "tube", "lure"],
	"par": 13,
	"solution": "→→T↓↓·↑←↓·→↓→↓",
}
