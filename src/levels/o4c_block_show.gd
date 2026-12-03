extends RefCounted

# 문어 버전: 카트로 시야 막기 보여 주기: 카트를 한 번 아래로 밀면 연구원 눈이 가려진다.
const DEF := {
	"id": "o4c-block-show",
	"rules": "octopus",
	"allowStill": true,  # 서 있는 연구원이 이 방의 핵심이라 일부러 세워 둔다 (levels_check 한 칸 경로 검사 예외)
	"floor": "B4",
	"title": "가림막",
	"tip": "카트 뒤는 안 보여요.",
	"talk": ["카트 뒤에 숨으면 안 보이려나?"],
	"teach": "cart_block",
	"map": [
		"######",
		"#S...#",
		"#.O..#",
		"#....#",
		"#....#",
		"#..E.#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 3]], "facing": 1},
	],
	"requires": ["statue"],
	"tutorial": true,
	"par": 6,
	"guide": "→↓→↓↓↓",
	"solution": "→↓→↓↓↓",
}
